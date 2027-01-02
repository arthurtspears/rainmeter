# Proposal

## Why

A bar can stay visually still while a skin relies on its scheduled actions.
We need a repeatable way to detect lost callbacks and measure their cost before
changing how Rainmeter schedules updates or redraws a skin.

## What Changes

- Add a Windows x64 qualification procedure for a clean native build and its
  existing unit tests. Identify the exact executable and library being measured.
- Provide a repeatable, isolated skin workload with a constant bar, a scripted
  input change and a visible action counter. Capture a trace from the original
  engine before defining the expected sequence.
- Provide a comparison report that checks observable behavior first, quantifies
  idle and active process CPU time, private bytes and working set, and
  identifies noisy or incompatible pairs. Preserve each metric separately
  so that a CPU saving cannot hide a higher memory footprint.
- Demonstrate the procedure with two independent runs of the same revision.
  Use that control to interpret later before and after comparisons.

## Capabilities

### New Capabilities

- `skin-workload-comparison`: Run a controlled skin workload and distinguish
  behavior differences, comparable measurements and inconclusive results.

### Modified Capabilities

None. There are no established fork specifications yet.

## Impact

This adds a developer-facing comparison capability. Initial implementation
belongs in test fixtures, an external driver and developer documentation.
It exercises the native launcher, runtime, measures, meters and actions without
changing production behavior or requiring third-party skins. No scheduling
extraction, optimization, public API, installer, CI rollout or managed host is
part of this change.
