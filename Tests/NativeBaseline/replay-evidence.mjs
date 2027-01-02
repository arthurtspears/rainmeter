// Validate the child observer's sanitized stdout protocol and completion gates.
// Raw stdout/stderr remain local. Only validated records, known gate names and
// bounded diagnostics are exposed. A failed child cannot qualify a replay.
import { compareRecords, recordProblem } from './compare-replay.mjs';

const markers = [
    'Owned handle, creation time, PID, session, image and loaded DLL verified; actual startup paths and English language match staged configuration.',
    'Ordinary exit PASS: targeted WM_COPYDATA delivered; process exit code 0; no remaining process or windows.',
    'Protected profile observation PASS: four absent paths watched; zero relevant events/errors; two registry parent name notifications unsignaled; all protected paths/keys still absent.',
    'Semantic settings and inventory PASS: Active returned to 0; all configured keys unchanged; staged data and fixture unchanged.',
    'SCHEDULED CHARACTERIZATION PASS: capture, lifecycle, ordinary exit and protected scope.',
];
const phases = [
    'arm protected state observation', 'launch and wait for initialization', 'inactive ready',
    'activation and scheduled inputs', 'refresh and repeated scheduled inputs',
    'explicit unload and destruction', 'post unload quiet interval', 'targeted ordinary quit',
    'post-exit profile and staged state',
];

function parseRecords(lines) {
    const records = [];
    for (const line of lines) {
        if (!line.includes('RM21_RECORD')) continue;
        try {
            if (!line.startsWith('RM21_RECORD ') || records.length >= 320 || line.length > 2048)
                throw new Error('Invalid record marker.');
            const json = line.slice('RM21_RECORD '.length);
            const record = JSON.parse(json);
            // This is a flat protocol: reject duplicate names (including
            // escaped aliases), not merely the last value chosen by JSON.parse.
            const keys = [...json.matchAll(/("(?:[^"\\]|\\.)*")\s*:/g)].map(m => JSON.parse(m[1]));
            if (new Set(keys).size !== keys.length) throw new Error('Duplicate field.');
            records.push(record);
        } catch {
            return { records, parseFailureAt: records.length + 1 };
        }
    }
    return { records, parseFailureAt: null };
}

function uniqueMatch(lines, pattern) {
    const found = lines.map(line => line.match(pattern)).filter(Boolean);
    return found.length === 1 ? found[0].slice(1) : null;
}

export function assessCapture(reference, stdout, childExit, hashes, buildHashes) {
    const lines = stdout.split(/\r?\n/);
    const { records, parseFailureAt } = parseRecords(lines);
    const comparison = compareRecords(reference, records);
    const validated = [];
    for (let i = 0; i < records.length; ++i) {
        if (recordProblem(records, i)) break;
        validated.push(records[i]);
    }
    const checkpoint = markers.map(marker => {
        const positions = lines.flatMap((line, i) => line === marker ? [i] : []);
        return positions.length === 1 ? positions[0] : -1;
    });
    const firstRecord = lines.findIndex(line => line.startsWith('RM21_RECORD '));
    const lastRecord = lines.findLastIndex(line => line.startsWith('RM21_RECORD '));
    const completion = checkpoint.every((p, i) => p >= 0 && (i === 0 || p > checkpoint[i - 1])) &&
        firstRecord > checkpoint[0] && lastRecord < checkpoint[1];
    const profileChecks = lines.filter(line => line ===
        'PROFILE PREFLIGHT PASS: current loaded non-special profile, known folders contained and not redirected; protected paths and keys absent; no Rainmeter processes or windows.').length;
    const consoleChecks = lines.filter(line => line === 'Interactive session type=console').length;
    const desktopChecks = profileChecks === 2 && consoleChecks === 2 &&
        lines.filter(line => line === 'DESKTOP PREFLIGHT PASS: provider-isolated machine, active interactive desktop, hidden-window observation, clean profile/instance baseline.').length === 1;
    const failurePhase = phases.find(p => lines.some(line => line.startsWith('Scheduled failure phase: ' + p + ';'))) ?? null;
    const cleanupFailure = lines.some(line => line.startsWith('Failure cleanup:'));
    const stagedExe = uniqueMatch(lines, /^Staged Rainmeter\.exe SHA256=([A-F0-9]{64})$/);
    const stagedDll = uniqueMatch(lines, /^Staged Rainmeter\.dll SHA256=([A-F0-9]{64})$/);
    const loaded = uniqueMatch(lines, /^Loaded Rainmeter\.exe SHA256=([A-F0-9]{64}); Rainmeter\.dll SHA256=([A-F0-9]{64})$/);
    const fixture = uniqueMatch(lines, /^Fixture Scheduled\.ini SHA256=([A-F0-9]{64})$/);
    const inputs = uniqueMatch(lines, /^Input manifest SHA256=([A-F0-9]{64})$/);
    const language = uniqueMatch(lines, /^English 1033\.rmlang SHA256=([A-F0-9]{64})$/);
    const identities = {
        stagedExe: stagedExe?.[0] ?? null,
        stagedDll: stagedDll?.[0] ?? null,
        loadedExe: loaded?.[0] ?? null,
        loadedDll: loaded?.[1] ?? null,
        fixture: fixture?.[0] ?? null,
        inputs: inputs?.[0] ?? null,
        language: language?.[0] ?? null,
    };
    const identitiesMatch = identities.stagedExe === buildHashes.exe &&
        identities.loadedExe === buildHashes.exe && identities.stagedDll === buildHashes.dll &&
        identities.loadedDll === buildHashes.dll && identities.fixture?.toLowerCase() === hashes['Fixture/Scheduled.ini'] &&
        identities.inputs?.toLowerCase() === hashes['inputs.json'] && identities.language !== null;
    const capturePassed = childExit === 0 && parseFailureAt === null && completion &&
        identitiesMatch && desktopChecks && !failurePhase && !cleanupFailure;
    const capture = {
        status: capturePassed ? 'PASS' : 'FAIL', childExit, completion, identitiesMatch,
        desktopChecks, profileChecks, consoleChecks,
        failurePhase, cleanupFailure, parseFailureAt, identities,
    };
    // A discrepant valid prefix is still valuable when the observer aborted.
    // Conversely, a truncated matching prefix or a failed completion gate
    // never becomes a successful behavioral replay.
    let status = comparison.status;
    if (comparison.status !== 'DIVERGENCE' && !capturePassed) status = 'INVALID_EVIDENCE';
    const diagnostic = parseFailureAt !== null && comparison.status !== 'DIVERGENCE'
        ? { code: 'MALFORMED_MARKER', actualPosition: parseFailureAt }
        : comparison.diagnostic ?? (capturePassed ? null : {
        code: 'CAPTURE_NOT_QUALIFIED', phase: failurePhase,
    });
    return {
        result: { status, comparisonStatus: comparison.status, capture, diagnostic,
            ...(comparison.counts ? { counts: comparison.counts, quiet: comparison.quiet } : {}) },
        records: validated,
    };
}
