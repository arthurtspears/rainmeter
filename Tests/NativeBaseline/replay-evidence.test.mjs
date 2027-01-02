import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync, rmSync, rmdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';
import { readFrozenReference, exitCode, compareRecords } from './compare-replay.mjs';
import { assessCapture } from './replay-evidence.mjs';
import { DuplicateJsonProperty, parseUniqueJson } from './strict-json.mjs';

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
function withOfflineRun(check) {
    const scratch = mkdtempSync(join(tmpdir(), 'rm22-controls-'));
    const path = join(scratch, 'records.json');
    try {
        return check(text => {
            writeFileSync(path, text);
            const child = spawnSync(process.execPath,
                [fileURLToPath(new URL('./compare-replay.mjs', import.meta.url)), path],
                { encoding: 'utf8' });
            assert.equal(child.error, undefined);
            assert.equal(child.stderr, '');
            return { exit: child.status, result: JSON.parse(child.stdout) };
        });
    } finally {
        rmSync(path, { force: true });
        rmdirSync(scratch);
    }
}

test('offline CLI actual exits 0, 1 and 2; does not rewrite frozen inputs', () => {
    withOfflineRun(run => {
        const records = copy();
        assert.equal(run(JSON.stringify(records)).exit, 0);
        records[10].barPixels = 42;
        assert.equal(run(JSON.stringify(records)).exit, 1);
        assert.equal(run(JSON.stringify(records.slice(0, 1))).exit, 2);
        assert.deepEqual(readFrozenReference().hashes, hashes);
    });
});

// Administrator reproduced this on the actual approved Task 2.2 stream,
// not a generated reference. Insert raw text, never serialize a duplicate
// object (which would erase the very defect under test).
const previousReplay = JSON.parse(readFileSync(new URL('./replay-result.json', import.meta.url), 'utf8')).records;
const rawReplay = JSON.stringify(previousReplay);
assert.equal(previousReplay[6].kind, 'visual');
assert.equal(previousReplay[6].barPixels, 40);
const firstBar = '"barPixels":40';

function reportControl(name, observed) {
    console.log('RM22_REPAIR_CONTROL ' + JSON.stringify({ name, ...observed }));
}
function assertDuplicate(name, raw, position) {
    withOfflineRun(run => {
        const observed = run(raw);
        reportControl(name, observed);
        assert.equal(observed.exit, 2);
        assert.equal(observed.result.status, 'INVALID_EVIDENCE');
        assert.equal(observed.result.diagnostic.code, 'DUPLICATE_JSON_PROPERTY');
        assert.equal(observed.result.diagnostic.actualPosition, position);
    });
}
test('offline CLI rejects conflicting repeated property at first visual', () => {
    assertDuplicate('literal-conflict', rawReplay.replace(firstBar, '"barPixels":150,"barPixels":40'), 7);
});
test('offline CLI rejects conflicting escaped alias at first visual', () => {
    assertDuplicate('escaped-conflict', rawReplay.replace(firstBar, String.raw`"barPixels":150,"barPixe\u006cs":40`), 7);
});
test('offline CLI rejects identical repeated property in later record', () => {
    const fragment = '"samples":' + previousReplay[79].samples;
    assertDuplicate('identical-late', rawReplay.replace(fragment, fragment + ',' + fragment), 80);
});
test('offline CLI accepts distinct records and unique escaped names; preserves actual divergence', () => {
    withOfflineRun(run => {
        const valid = run(rawReplay.replace(firstBar, String.raw`"barPixe\u006cs":40`));
        reportControl('unique-escaped', valid);
        assert.equal(valid.exit, 0);
        assert.equal(valid.result.counts.records, 81);
        const different = run(rawReplay.replace(firstBar, '"barPixels":150'));
        reportControl('unmasked-divergence', different);
        assert.equal(different.exit, 1);
        assert.equal(different.result.diagnostic.field, 'barPixels');
        assert.equal(different.result.diagnostic.actualPosition, 7);
        const malformed = run(rawReplay.slice(0, -1));
        reportControl('malformed-syntax', malformed);
        assert.equal(malformed.exit, 2);
        assert.equal(malformed.result.status, 'INVALID_EVIDENCE');
    });
});
test('offline invalid duplicate preserves earlier valid behavioral discrepancy', () => {
    const fragment = '"samples":' + previousReplay[79].samples;
    const raw = rawReplay.replace(firstBar, '"barPixels":150')
        .replace(fragment, fragment + ',' + fragment);
    withOfflineRun(run => {
        const observed = run(raw);
        reportControl('offline-earlier-divergence', observed);
        assert.equal(observed.exit, 2);
        assert.equal(observed.result.status, 'INVALID_EVIDENCE');
        assert.deepEqual(observed.result.diagnostic, { code: 'DUPLICATE_JSON_PROPERTY', actualPosition: 80 });
        assert.equal(observed.result.earlierDivergence.code, 'FIELD_MISMATCH');
        assert.equal(observed.result.earlierDivergence.actualPosition, 7);
        assert.equal(observed.result.earlierDivergence.field, 'barPixels');
        assert.equal(observed.result.earlierDivergence.observed, 150);
    });
});
test('unique JSON decoding respects object scope, escaped delimiters and private names', () => {
    const valid = String.raw`[{"k":{"k":1},"s":"a\\\"}]:b"},{"k":2}]`;
    assert.deepEqual(parseUniqueJson(valid), JSON.parse(valid));
    const nested = String.raw`[{"k":1},{"k":{"private-name":1,"private-\u006eame":2}}]`;
    assert.throws(() => parseUniqueJson(nested), error =>
        error instanceof DuplicateJsonProperty && error.actualPosition === 2 &&
        !error.message.includes('private-name'));
    withOfflineRun(run => {
        const observed = run(nested);
        assert.equal(observed.exit, 2);
        assert.deepEqual(observed.result, {
            status: 'INVALID_EVIDENCE', diagnostic: { code: 'DUPLICATE_JSON_PROPERTY', actualPosition: 2 },
        });
        reportControl('private-nested-duplicate', observed);
    });
    assert.throws(() => parseUniqueJson('[{"k":1,}]'), SyntaxError);
});
test('live capture rejects escaped duplicate and retains earlier valid divergence on later malformed marker', () => {
    const original = protocol(copy());
    const alias = original.replace(firstBar, String.raw`"barPixels":150,"barPixe\u006cs":40`);
    const bad = assess(alias);
    assert.equal(bad.result.status, 'INVALID_EVIDENCE');
    assert.equal(bad.result.capture.status, 'FAIL');
    assert.equal(bad.result.diagnostic.code, 'MALFORMED_MARKER');
    assert.equal(bad.result.diagnostic.actualPosition, 7);
    assert.equal(bad.records.length, 6);
    reportControl('live-escaped-conflict', { exit: exitCode(bad.result), result: bad.result });

    const records = copy();
    records[6].barPixels = 150;
    const later = '"samples":' + records[79].samples;
    const partial = assess(protocol(records).replace(later, later + ',' + later));
    assert.equal(partial.result.status, 'DIVERGENCE');
    assert.equal(partial.result.diagnostic.actualPosition, 7);
    assert.equal(partial.result.capture.status, 'FAIL');
    assert.equal(partial.result.capture.parseFailureAt, 80);
    reportControl('live-earlier-divergence', { exit: exitCode(partial.result), result: partial.result });
});
