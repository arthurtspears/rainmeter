// Ordered comparison of the frozen Task 2.1 workload; no desktop or I/O in
// compareRecords. Node >=20.19 (the existing planning toolchain), no packages.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { DuplicateJsonProperty, parseUniqueJson } from './strict-json.mjs';

const frozen = {
    'reference.json': '4dda93b20813942935665d71c22eaef5241d9f2a3a7cffdc744bc1578c9e9e52',
    'Fixture/Scheduled.ini': 'c81477f6bed76c39ec7df93d70460586f7cfac19fa643596a9ff569906ec0325',
    'inputs.json': '6c90ee2db5d386454816bc44a219212ca8a57bc2a5d0196bd123fc5785a74fa6',
};
export function readFrozenReference() {
    const contents = {};
    for (const [path, sha] of Object.entries(frozen)) {
        const data = readFileSync(new URL(path, import.meta.url));
        if (createHash('sha256').update(data).digest('hex') !== sha)
            throw new Error('Frozen reference input mismatch: ' + path);
        contents[path] = data;
    }
    return { reference: JSON.parse(contents['reference.json']), hashes: { ...frozen } };
}

const integer = (v, min = 0, max = Number.MAX_SAFE_INTEGER) =>
    Number.isSafeInteger(v) && v >= min && v <= max;
const oneOf = (...values) => v => values.includes(v);
const boolean = v => typeof v === 'boolean';
const positive = v => integer(v, 1);
const nonnegative = v => integer(v);
const schemas = {
    command: { command: oneOf('activate', 'refresh', 'unload', 'quit') },
    callback: {
        section: oneOf('Fast', 'Slow', 'Bar', 'Skin'),
        action: oneOf('update', 'change', 'refresh', 'close'),
        tick: positive, step: nonnegative, fast: nonnegative, slow: nonnegative, actions: nonnegative,
    },
    visual: {
        boundary: positive, tick: positive, step: nonnegative,
        barPixels: v => integer(v, 0, 160), counterPixels: v => integer(v, 0, 160),
        visibleActions: v => integer(v, 0, 10),
        x: nonnegative, y: nonnegative, width: positive, height: positive,
        dpi: positive, displayWidth: positive, displayHeight: positive, settledSamples: positive,
    },
    removal: { closeBoundary: positive, windowDestroyed: boolean, trayNull: boolean, processAlive: boolean },
    quiet: { durationMs: nonnegative, samples: nonnegative, callbacks: nonnegative, processAlive: boolean },
};
const phase = oneOf('inactive', 'startup', 'scheduled-initial', 'refresh', 'scheduled-refresh', 'unload', 'quiet', 'quit');
const isRecord = r => r !== null && typeof r === 'object' && !Array.isArray(r);
const owns = (o, key) => Object.hasOwn(o, key);

function event(r) {
    if (r.kind === 'callback') return r.section + '.' + r.action;
    if (r.kind === 'command') return 'command.' + r.command;
    return r.kind;
}

// Validated fields only; never echo arbitrary malformed source text.
function location(a, e, i) {
    const r = a ?? e;
    return {
        phase: r?.phase ?? null,
        expectedPosition: e ? i + 1 : null,
        actualPosition: a ? i + 1 : null,
        tick: r?.tick ?? null,
        boundary: r?.boundary ?? r?.closeBoundary ?? null,
    };
}
function invalid(code, i, field, e, a) {
    // Invalid input is not safe to echo; expected record values are trusted.
    return { status: 'INVALID_EVIDENCE', diagnostic: {
        code, ...location(null, e, i), actualPosition: a ? i + 1 : null,
        field, expected: e && owns(e, field) ? e[field] : null, observed: null,
    } };
}
function difference(code, i, field, e, a, expected, observed, extras = {}) {
    return { status: 'DIVERGENCE', diagnostic: {
        code, ...location(a, e, i), field, expected, observed, ...extras,
    } };
}

// Only protocol shape and correlation, not expected values. In particular a
// late callback, an independently wrong counter, or a swapped action remains
// an observation for the comparator, rather than disappearing at this gate.
export function recordProblem(records, i) {
    const r = records[i];
    if (!isRecord(r) || typeof r.kind !== 'string' || !owns(schemas, r.kind)) return 'kind';
    if (r.seq !== i + 1) return 'seq';
    if (!phase(r.phase)) return 'phase';
    const fields = schemas[r.kind];
    for (const [key, check] of Object.entries(fields))
        if (!owns(r, key) || !check(r[key])) return key;
    if (Object.keys(r).length !== Object.keys(fields).length + 3) return 'unknownProperty';
    if (r.kind === 'visual') {
        const target = records[r.boundary - 1];
        if (r.boundary >= r.seq || target?.kind !== 'callback' ||
            target.section !== 'Skin' || target.action !== 'update' ||
            target.tick !== r.tick || target.step !== r.step || target.phase !== r.phase ||
            records.slice(r.boundary, i).some(x => x?.kind === 'callback' &&
                x.section === 'Skin' && x.action === 'update')) return 'boundary';
        if (r.counterPixels !== r.visibleActions * 16) return 'counterEncoding';
    }
    if (r.kind === 'removal') {
        const target = records[r.closeBoundary - 1];
        if (r.closeBoundary >= r.seq || target?.kind !== 'callback' ||
            target.section !== 'Skin' || target.action !== 'close' ||
            target.phase !== r.phase) return 'closeBoundary';
    }
    if (r.kind === 'quiet' && r.durationMs < 4500) return 'durationMs';
    if (r.kind === 'quiet' && r.samples === 0) return 'samples';
    return null;
}
function sameEvent(a, b) {
    return a && b && a.phase === b.phase && event(a) === event(b) &&
        a.tick === b.tick && a.step === b.step;
}

export function compareRecords(reference, actual) {
    if (!Array.isArray(reference) || reference.length !== 81 ||
        reference.some((_, i) => recordProblem(reference, i)))
        return invalid('INVALID_REFERENCE', 0, 'records', null, null);
    if (!Array.isArray(actual) || actual.length > 320)
        return invalid('INVALID_STREAM', 0, 'records', null, null);

    for (let i = 0; i < Math.max(reference.length, actual.length); ++i) {
        const e = reference[i], a = actual[i];
        if (i >= actual.length) {
            const result = invalid('INCOMPLETE_STREAM', i, 'event', e, null);
            result.diagnostic.expected = event(e);
            return result;
        }
        const problem = recordProblem(actual, i);
        if (problem) return invalid('MALFORMED_RECORD', i, problem, e, true);
        if (!e) return difference('EXTRA_EVENT', i, 'event', e, a, null, event(a));

        if (!sameEvent(e, a)) {
            const nextActual = actual[i + 1];
            const nextExpected = reference[i + 1];
            const validNext = nextActual && !recordProblem(actual, i + 1);
            // One-record lookahead is diagnostic only. No shifted indices,
            // edits, sorting or resynchronization are used to accept a stream.
            if (validNext && sameEvent(e, nextActual) && sameEvent(nextExpected, a))
                return difference('REORDERED_EVENT', i, 'event', e, a, event(e), event(a));
            if (sameEvent(nextExpected, a))
                return difference('MISSING_EVENT', i, 'event', e, a, event(e), null,
                    { tick: e.tick ?? null, nextObserved: event(a) });
            if ((validNext && sameEvent(e, nextActual)) ||
                (a.kind === 'callback' && reference[i - 1]?.kind === 'removal'))
                return difference('EXTRA_EVENT', i, 'event', e, a, null, event(a),
                    reference[i - 1]?.kind === 'removal' ? { removalBoundary: i } : {});
            if (event(e) !== event(a))
                return difference('EVENT_MISMATCH', i, 'event', e, a, event(e), event(a));
        }
        for (const field of ['phase', 'kind', ...Object.keys(schemas[e.kind])]) {
            if (e.kind === 'quiet' && (field === 'durationMs' || field === 'samples')) continue;
            if (e.kind === 'visual' && field === 'barPixels' && Math.abs(e[field] - a[field]) <= 1) continue;
            if (e[field] !== a[field])
                return difference('FIELD_MISMATCH', i, field, e, a, e[field], a[field]);
        }
    }
    const quiet = actual.find(r => r.kind === 'quiet');
    return { status: 'PASS', counts: {
        records: actual.length, callbacks: actual.filter(r => r.kind === 'callback').length,
        visual: actual.filter(r => r.kind === 'visual').length,
    }, quiet: { durationMs: quiet.durationMs, samples: quiet.samples } };
}

// Invalid offline input is not an observed behavioral comparison. If a
// complete, valid prefix already proved divergence, retain that diagnostic
// separately without treating the malformed entire file as valid evidence.
function compareOfflineText(reference, text) {
    try {
        return compareRecords(reference, parseUniqueJson(text));
    } catch (error) {
        if (!(error instanceof DuplicateJsonProperty)) throw error;
        const result = { status: 'INVALID_EVIDENCE', diagnostic: {
            code: 'DUPLICATE_JSON_PROPERTY', actualPosition: error.actualPosition,
        } };
        if (error.prefixEnd !== null) {
            try {
                const prefix = compareRecords(reference, parseUniqueJson(text.slice(0, error.prefixEnd) + ']'));
                if (prefix.status === 'DIVERGENCE') result.earlierDivergence = prefix.diagnostic;
            } catch {
                // The prior text was not a complete valid JSON prefix.
            }
        }
        return result;
    }
}

export const exitCode = result => ({ PASS: 0, DIVERGENCE: 1, INVALID_EVIDENCE: 2 })[result.status] ?? 2;

// Offline comparison accepts only a supplied array of sanitized records;
// even a match here is not evidence of a live qualified capture.
if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
    let result;
    try {
        if (process.argv.length !== 3) throw new Error('Expected record array file.');
        const { reference } = readFrozenReference();
        const bytes = readFileSync(process.argv[2]);
        if (bytes.length > 1024 * 1024) throw new Error('Record file too large.');
        result = compareOfflineText(reference.records, bytes.toString('utf8'));
    } catch {
        result = { status: 'INVALID_EVIDENCE', diagnostic: { code: 'INPUT_READ_OR_IDENTITY' } };
    }
    console.log(JSON.stringify(result));
    process.exitCode = exitCode(result);
}
