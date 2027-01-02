# Make existing skins cheaper to run

Measure the CPU time and memory needed to keep an existing skin up to date.
A lower number only helps if users still see the right values,
their actions run on schedule and their graphs keep the right history.

## Resume here

At setup on 2026-12-29, fork and upstream `master` shared
[638f0309b20c44c1117e9646c9e60d75627cfcb4](https://github.com/rainmeter/rainmeter/commit/638f0309b20c44c1117e9646c9e60d75627cfcb4).
That source is the initial reference. Preserve it when upstream advances.
The [architecture notes](Architecture.md) trace the relevant code. The
[development guide](Development.md) distinguishes verified setup from Windows work.

The first proposed change is [establish-native-performance-baseline](../openspec/changes/establish-native-performance-baseline/proposal.md).
Read its [design](../openspec/changes/establish-native-performance-baseline/design.md),
[scenarios](../openspec/changes/establish-native-performance-baseline/specs/skin-workload-comparison/spec.md)
and [task list](../openspec/changes/establish-native-performance-baseline/tasks.md).
Task 1.1 qualification is recorded in the [original native build record](NativeBaseline.md).
Tasks 1.1, 1.2 and 2.1 are promoted; see the
[disposable desktop record](DisposableDesktop.md). Task 2.1 characterization
is recorded in the [scheduled update reference](ScheduledUpdateBaseline.md),
with its [fixture](../Tests/NativeBaseline/Fixture/Scheduled.ini),
[inputs](../Tests/NativeBaseline/inputs.json),
[checked procedure](../Tests/NativeBaseline/Capture-ScheduledUpdate.ps1) and
[observed reference data](../Tests/NativeBaseline/reference.json).
Task 2.2 fresh replay and comparison is [recorded](ScheduledUpdateReplay.md)
with [renewed repair evidence](../Tests/NativeBaseline/replay-repair-01-result.json),
[original historical evidence](../Tests/NativeBaseline/replay-result.json),
[comparator](../Tests/NativeBaseline/compare-replay.mjs) and
[offline controls](../Tests/NativeBaseline/compare-replay.test.mjs), proposed
for review. No performance result exists yet.

At each handoff check Git and the current PR first. Reconcile the task list
with actual evidence. Update these links on graduation. Record the last
reproducible result, the next decision and any reason work cannot continue.
Avoid maintaining a second copy of task progress here.

## Performance priorities and sequence

Existing skins should benefit without editing an INI or installing a new
provider. Keep idle overhead low and evaluate smoothness and foreground
impact on hardware representative of the claim.

| Priority | What guides the decision | When |
| --- | --- | --- |
| P0 | Existing behavior, idle and active CPU, private bytes and working set | S1-S3 and every candidate |
| P0 | Responsiveness, frame pacing and foreground application impact | Representative desktop and gaming trials from S4 |
| P1 | GPU time and memory, acquisition calls, allocations, dispatches, redraws, presents and waits | When cheap to observe or needed to explain a result |

Action order and counts required to prove behavior remain mandatory.
Extra profiling counters are optional. Keep their overhead outside clean
timing runs. Investigate GPU and compositor cost before crediting offload.

1. **S1-S3.** Qualify native isolation, protect behavior through replay
   and driver failure tests, then establish repeatable CPU and memory
   controls. Finish the [active change](../openspec/changes/establish-native-performance-baseline/tasks.md)
   before broadening the workload.
2. **S4.** Baseline representative desktops on the original engine.
   Start with the [workload plan](DesktopPerformance.md). Record environment
   gaps explicitly. Keep available tests moving when a display is unavailable.
3. **S5.** Profile the dominant cost under a workload that reproduces it.
   Test acquisition, layout, drawing and presentation hypotheses against
   measured evidence. Select a bounded experiment or record why to defer.
4. **S6.** Make one native optimization with a focused regression test.
   Compare against the last accepted build and periodically the pinned
   original and a separately identified newer upstream. Repeat the control,
   representative workloads and affected compatibility cases. Publish
   regressions and unresolved trade-offs alongside gains.

S4 onward is a research sequence. Scope the next OpenSpec change from the
completed control. Keep fixes separate from extraction and performance PRs.

Use [the contribution route](Branching.md) for isolated tests, corrections
and optimizations. A broad refactor need never be the price of taking a fix.

## Future options and what would justify them

These are research questions. They carry no implementation approval.

| Idea | First useful experiment | Constraint |
| --- | --- | --- |
| Host the native application | Evaluate [process ownership](factory-baseline.md) with clean startup, failure and exit | Keep normal standalone operation and the existing plugin boundary |
| Skin editor and designer | Round-trip one INI with includes, comments, variables, encodings and style inheritance, then preview through the native engine | A no-op edit must preserve the user's files |
| Inspector and profiler | Relate one slow update to a named measure or meter using the same evidence as the tests | Measure probe overhead and keep data collection opt-in |
| LLM skin authoring through MCP | Edit a disposable copy, validate, render with simulated sensor values, inspect the result and offer a reversible patch | A model gets no ambient desktop, command, plugin, network, install or publish authority |
| Packaging and compatibility | Validate the result against an unmodified release with the intended Lua bindings and dependencies | Review third-party rights and distribution separately |

Keep a human editor and an agent client on the same narrow services if those
services prove useful. A managed rewrite would need a separate case based on
compatibility and measured cost. It is unnecessary for this baseline.
