# Spec Delta

## Purpose

Let contributors compare the desktop cost of two native Rainmeter builds
without crediting a build for skipping observable work.

## ADDED Requirements

### Requirement: Identify and isolate a run

The comparison tool SHALL identify the source revision, binary hashes, build
configuration and toolchain, Windows environment, display, workload revision,
settings and sampling protocol for each run. It SHALL confine test state and
cleanup to a disposable session it owns.

#### Scenario: An existing session could receive a test command
- **WHEN** the tool cannot distinguish its target from a user's running instance
- **THEN** it stops before issuing commands, reports the isolation failure and leaves the existing instance and settings untouched

#### Scenario: A run terminates early
- **WHEN** the owned session times out or fails to finish the workload
- **THEN** the report marks the run incomplete, names the failed phase and excludes it from performance conclusions
- **AND** cleanup acts only on verified test-owned resources and reports any leftovers

### Requirement: Detect observable changes

The tool SHALL compare ordered update and change actions, visible counter and
bar state against a reviewed native reference for the same sequence of inputs.
It SHALL distinguish startup, steady updates, refresh and unload.

#### Scenario: The bar holds its value
- **WHEN** the candidate shows the expected bar value but omits a scheduled action
- **THEN** the comparison identifies the first missing event and reports a behavioral mismatch regardless of CPU cost

#### Scenario: Input changes and the skin refreshes
- **WHEN** the fixture steps to a second value, refreshes and unloads
- **THEN** the comparison checks event order, phase boundaries and visible checkpoints against the reference and flags unexpected events after unload

### Requirement: Report comparable cost

The tool SHALL report separate idle and active process CPU time per elapsed
second with units, raw repetitions, sample counts, spread and the comparison
decision. A performance claim SHALL require matching behavior, equivalent
conditions and a difference beyond the declared repeatability threshold.

#### Scenario: Repeatability control
- **WHEN** two independent series from the same binaries complete under matched conditions
- **THEN** the report records observed variation as a control without claiming an improvement

#### Scenario: Candidate and reference can be compared
- **WHEN** the behavioral checks pass, conditions match and a measured difference exceeds the predeclared noise threshold
- **THEN** the report gives the signed difference for the affected workload and retains the evidence needed to reproduce it

#### Scenario: Comparison lacks evidence
- **WHEN** a required identity is missing, conditions differ, samples are insufficient or the observed difference falls within noise
- **THEN** the report labels the cost comparison inconclusive with a reason and makes no speedup claim
