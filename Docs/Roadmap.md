# Make existing skins cheaper to run

The first question is how much CPU Rainmeter needs to keep an existing skin
up to date. A lower number only helps if users still see the right values,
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
with [fresh evidence](../Tests/NativeBaseline/replay-result.json),
[comparator](../Tests/NativeBaseline/compare-replay.mjs) and
[offline controls](../Tests/NativeBaseline/compare-replay.test.mjs), proposed
for review. No performance result exists yet.

At each handoff check Git and the current PR first. Reconcile the task list
with actual evidence. Update these links on graduation. Record the last
reproducible result, the next decision and any reason work cannot continue.
Avoid maintaining a second copy of task progress here.

## How to grow the investigation

1. Establish the reference on a small skin. Deliberately remove an event
   from a test trace and confirm the comparison detects it.
2. Extend characterization where the next extraction needs it. Candidates
   include dynamic options, paused and disabled measures, forced updates,
   visibility changes, skipped ticks, transitions and nested action dispatch.
   A narrow first extraction might separate divider eligibility from action
   dispatch. Let traces and code dependencies determine the order.
3. Add focused tests to each extracted piece. Keep the original end-to-end
   checks. Record the previous accepted build against every runtime change,
   plus periodic comparisons to the original and a separately pinned newer
   upstream. Compare under matching conditions. Report regressions too.
4. Expand to representative user workloads. Start with the bundled
   [illustro System](../Build/Skins/illustro/System/System.ini) skin. A local,
   trusted [Gadgets](https://github.com/SilverAzide/Gadgets) All CPU Meter
   installation is a candidate for higher load. Pin the actual package,
   configuration, enabled components and sensor dependencies. Distinguish
   configured sections from active work. Keep third-party content external.
5. Profile before selecting a fix. Investigate layout, text caching, duplicate
   acquisition, callback cost or redraw work only where evidence points.
   Add targeted measurements such as redraw count, allocation rate, GPU cost
   or tail latency at that point. Verify a gain survives ordinary workloads.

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
