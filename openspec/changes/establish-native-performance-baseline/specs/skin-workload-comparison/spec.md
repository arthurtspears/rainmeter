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

For idle and active conditions the tool SHALL report process CPU milliseconds
per elapsed second, private bytes and total working set bytes separately.
It SHALL retain raw measurements, units, sample counts, spread, protocol
and a decision for each metric and condition. A performance claim SHALL
require matching behavior, equivalent conditions and a difference beyond
the declared repeatability threshold for that metric and condition.

#### Scenario: Memory sampling is incomplete
- **WHEN** a memory counter fails its declared coverage rule
- **THEN** the report identifies the gap, marks that metric inconclusive and makes no overall improvement claim
- **AND** failed reads are never replaced with zero or another metric

#### Scenario: CPU and memory move in opposite directions
- **WHEN** a repeatable CPU reduction accompanies a repeatable increase in private bytes or working set
- **THEN** the report shows both signed changes as a trade-off and preserves the separate memory readings

#### Scenario: Repeatability control
- **WHEN** two independent series from the same binaries complete under matched conditions
- **THEN** the report records observed variation as a control without claiming an improvement

#### Scenario: Candidate and reference can be compared
- **WHEN** the behavioral checks pass, conditions match and a measured difference exceeds the predeclared noise threshold
- **THEN** the report gives the signed difference for the affected workload and retains the evidence needed to reproduce it

#### Scenario: Comparison lacks evidence
- **WHEN** a required run identity is missing, behavior differs, the run is incomplete or conditions differ
- **THEN** the report excludes the pair from performance claims and gives the reason

#### Scenario: A metric lacks resolution
- **WHEN** a metric has insufficient samples, inconsistent direction or a median difference within its noise floor
- **THEN** the report labels that result inconclusive with a reason and makes no improvement claim for it
