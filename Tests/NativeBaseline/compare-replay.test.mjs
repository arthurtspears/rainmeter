import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { compareRecords } from './compare-replay.mjs';

const reference = JSON.parse(readFileSync(new URL('./reference.json', import.meta.url))).records;
const copy = () => structuredClone(reference);

// Preserve original boundary targets by object identity, then restore sequential
// numbering after the mutation. A test must not fail merely on stale numbering.
function edit(mutate) {
    const records = copy();
    const boundaries = records.filter(r => r.kind === 'visual' || r.kind === 'removal')
        .map(r => [r, r.kind === 'visual' ? 'boundary' : 'closeBoundary',
            records[(r.boundary ?? r.closeBoundary) - 1]]);
    mutate(records);
    records.forEach((r, i) => { r.seq = i + 1; });
    for (const [record, field, target] of boundaries) {
        assert.ok(records.includes(target));
        record[field] = target.seq;
    }
    return records;
}

function mismatch(records, code, phase, position, field, expected, observed) {
    const result = compareRecords(reference, records);
    assert.equal(result.status, 'DIVERGENCE');
    const d = result.diagnostic;
    assert.deepEqual([d.code, d.phase, d.expectedPosition, d.actualPosition, d.field,
        d.expected, d.observed], [code, phase, position, position, field, expected, observed]);
    console.log('RM22_CONTROL ' + JSON.stringify(result));
    return d;
}

test('missing Bar.update on unchanged fill', () => {
    const d = mismatch(edit(r => r.splice(8, 1)), 'MISSING_EVENT', 'scheduled-initial',
        9, 'event', 'Bar.update', null);
    assert.equal(d.tick, 2);
    assert.equal(d.nextObserved, 'Skin.update');
});
test('swapped Fast update/change', () => {
    const d = mismatch(edit(r => { [r[16], r[17]] = [r[17], r[16]]; }),
        'REORDERED_EVENT', 'scheduled-initial', 17, 'event', 'Fast.update', 'Fast.change');
    assert.equal(d.tick, 4);
});
test('wrong counter with correct callbacks and green fill', () => {
    const r = copy();
    r[10].counterPixels = 16;
    r[10].visibleActions = 1;
    const d = mismatch(r, 'FIELD_MISMATCH', 'scheduled-initial', 11, 'counterPixels', 32, 16);
    assert.equal(d.boundary, 10);
    assert.equal(d.tick, 2);
});
test('extra callback after confirmed removal even with quiet reporting zero', () => {
    const d = mismatch(edit(r => r.splice(79, 0, { ...r[77], action: 'update', phase: 'quiet' })),
        'EXTRA_EVENT', 'quiet', 80, 'event', null, 'Skin.update');
    assert.equal(d.tick, 14);
    assert.equal(d.removalBoundary, 79);
});
test('wrong green bar, correct counter', () => {
    const r = copy();
    r[10].barPixels = 42;
    const d = mismatch(r, 'FIELD_MISMATCH', 'scheduled-initial', 11, 'barPixels', 40, 42);
    assert.equal(d.tick, 2);
});
test('timing variation and one pixel tolerance pass', () => {
    const r = copy();
    r[79].durationMs = 4700;
    r[79].samples = 31;
    r[10].barPixels = 41;
    const result = compareRecords(reference, r);
    assert.equal(result.status, 'PASS');
    assert.deepEqual(result.counts, { records: 81, callbacks: 61, visual: 14 });
    assert.deepEqual(result.quiet, { durationMs: 4700, samples: 31 });
    console.log('RM22_CONTROL ' + JSON.stringify(result));
});
test('truncated and malformed evidence do not pass', () => {
    const truncated = compareRecords(reference, copy().slice(0, -1));
    assert.equal(truncated.status, 'INVALID_EVIDENCE');
    assert.equal(truncated.diagnostic.code, 'INCOMPLETE_STREAM');
    assert.equal(truncated.diagnostic.expectedPosition, 81);
    const bad = copy();
    bad[10].counterPixels = '32';
    const malformed = compareRecords(reference, bad);
    assert.equal(malformed.status, 'INVALID_EVIDENCE');
    assert.equal(malformed.diagnostic.actualPosition, 11);
    console.log('RM22_CONTROL ' + JSON.stringify(truncated));
    console.log('RM22_CONTROL ' + JSON.stringify(malformed));
});
