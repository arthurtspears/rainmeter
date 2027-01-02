import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, writeFileSync, rmSync, rmdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';
import { readFrozenReference, exitCode, compareRecords } from './compare-replay.mjs';
import { assessCapture } from './replay-evidence.mjs';

const { reference, hashes } = readFrozenReference();
const copy = () => structuredClone(reference.records);
const build = { exe: 'A'.repeat(64), dll: 'B'.repeat(64) };
const profile = 'PROFILE PREFLIGHT PASS: current loaded non-special profile, known folders contained and not redirected; protected paths and keys absent; no Rainmeter processes or windows.';
const end = [
    'Ordinary exit PASS: targeted WM_COPYDATA delivered; process exit code 0; no remaining process or windows.',
    'Protected profile observation PASS: four absent paths watched; zero relevant events/errors; two registry parent name notifications unsignaled; all protected paths/keys still absent.',
    'Semantic settings and inventory PASS: Active returned to 0; all configured keys unchanged; staged data and fixture unchanged.',
    'SCHEDULED CHARACTERIZATION PASS: capture, lifecycle, ordinary exit and protected scope.',
];
const protocol = (records, tail = end) => [
    'Interactive session type=console', profile,
    'DESKTOP PREFLIGHT PASS: provider-isolated machine, active interactive desktop, hidden-window observation, clean profile/instance baseline.',
    'Staged Rainmeter.exe SHA256=' + build.exe, 'Staged Rainmeter.dll SHA256=' + build.dll,
    'Fixture Scheduled.ini SHA256=' + hashes['Fixture/Scheduled.ini'].toUpperCase(),
    'Input manifest SHA256=' + hashes['inputs.json'].toUpperCase(),
    'English 1033.rmlang SHA256=' + 'C'.repeat(64),
    'Interactive session type=console', profile,
    'Owned handle, creation time, PID, session, image and loaded DLL verified; actual startup paths and English language match staged configuration.',
    'Loaded Rainmeter.exe SHA256=' + build.exe + '; Rainmeter.dll SHA256=' + build.dll,
    ...records.map(r => 'RM21_RECORD ' + JSON.stringify(r)), ...tail,
].join('\r\n') + '\r\n';
const assess = (stdout, exit = 0) => assessCapture(reference.records, stdout, exit, hashes, build);

test('complete evidence protocol passes; identical trace alone does not qualify capture', () => {
    const result = assess(protocol(copy())).result;
    assert.equal(result.status, 'PASS');
    assert.equal(result.capture.status, 'PASS');
    assert.equal(exitCode(result), 0);
    const failed = assess(protocol(copy()), 7).result;
    assert.equal(failed.status, 'INVALID_EVIDENCE');
    assert.equal(failed.comparisonStatus, 'PASS');
    assert.equal(exitCode(failed), 2);
    assert.equal(assess(protocol(copy(), [])).result.status, 'INVALID_EVIDENCE');
    assert.equal(assess(protocol(copy()).replace(build.exe, '0'.repeat(64))).result.status, 'INVALID_EVIDENCE');
});
test('capture abort after emitted wrong visual keeps localized divergence', () => {
    const records = copy().slice(0, 11);
    records[10].counterPixels = 16;
    records[10].visibleActions = 1;
    const { result, records: retained } = assess(protocol(records, [
        'Scheduled failure phase: activation and scheduled inputs; RuntimeException',
    ]), 1);
    assert.equal(result.status, 'DIVERGENCE');
    assert.equal(result.capture.status, 'FAIL');
    assert.equal(result.capture.failurePhase, 'activation and scheduled inputs');
    assert.equal(result.diagnostic.actualPosition, 11);
    assert.equal(result.diagnostic.field, 'counterPixels');
    assert.equal(retained.length, 11);
    assert.equal(exitCode(result), 1);
    console.log('RM22_CONTROL ' + JSON.stringify(result));
});
test('malformed marker, bad sequence, broken boundary, short quiet and zero samples fail', () => {
    const text = protocol(copy()).replace('"kind":"command","command":"activate"', '"kind":"command","kind":"command","command":"activate"');
    const bad = assess(text);
    assert.equal(bad.result.status, 'INVALID_EVIDENCE');
    assert.equal(bad.result.diagnostic.code, 'MALFORMED_MARKER');
    assert.equal(bad.records.length, 0);
    for (const [position, field, value] of [[11, 'seq', 99], [11, 'boundary', 9],
        [80, 'durationMs', 4499], [80, 'samples', 0]]) {
        const records = copy();
        records[position - 1][field] = value;
        const result = compareRecords(reference.records, records);
        assert.equal(result.status, 'INVALID_EVIDENCE');
        assert.equal(result.diagnostic.actualPosition, position);
        assert.equal(result.diagnostic.field, field);
    }
});
test('offline CLI actual exits 0, 1 and 2; does not rewrite frozen inputs', () => {
    const scratch = mkdtempSync(join(tmpdir(), 'rm22-controls-'));
    try {
        const path = join(scratch, 'records.json');
        const run = records => {
            writeFileSync(path, JSON.stringify(records));
            return spawnSync(process.execPath, [fileURLToPath(new URL('./compare-replay.mjs', import.meta.url)), path], { encoding: 'utf8' });
        };
        const records = copy();
        assert.equal(run(records).status, 0);
        records[10].barPixels = 42;
        assert.equal(run(records).status, 1);
        assert.equal(run(records.slice(0, 1)).status, 2);
        assert.deepEqual(readFrozenReference().hashes, hashes);
    } finally {
        // Only the file we created, then its unique empty directory.
        rmSync(join(scratch, 'records.json'), { force: true });
        rmdirSync(scratch);
    }
});
