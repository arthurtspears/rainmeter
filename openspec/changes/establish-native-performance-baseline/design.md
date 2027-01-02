# Design

## Context

See [motivation](proposal.md), the [observed update path](../../../Docs/Architecture.md)
and the [comparison contract](specs/skin-workload-comparison/spec.md).
A plausible shortcut in the bar update path would also change the action
sequence. There is no measured bottleneck yet.

## Goals / Non-Goals

Make a small workload reproducible before changing production code. Establish
a behavior reference and quantify the repeatability of CPU and memory measurements.
Avoid a general benchmark framework, a rewrite of the build, or a claim that
this workload represents every desktop.

## Decisions

| Existing fit | Gap | First response |
| --- | --- | --- |
| Release x64 build and native test targets | No repeatable link from a measured process to tested inputs | Record build commands, source, tool versions, native results and hashes |
| Native skin settings, actions and bar rendering | A screenshot cannot prove an action ran | Drive a local fixture and compare an ordered trace plus visual checkpoints |
| Windows process accounting | Whole-process samples cannot identify a slow function | Measure a stable baseline now and add narrower probes only for a specific hypothesis |
| DLL launcher and process-level state | No verified embedded test host | Run outside the measured process in a disposable interactive Windows session |

### Separate behavior from cost

Use an authored offline skin with a bounded input sequence, for example
25, 25, 75, 75 on a 0-100 scale. Use a normal divider and a slower divider
to expose missed or doubled callbacks. Record section identity, action kind,
sequence number, input and phase. Include an action-driven counter and a bar
checkpoint. Observe startup separately from regular updates. Repeat after
refresh and observe a bounded quiet period after unload. Capture a reference
from the pinned, unmodified engine. Review the sequence against the source
before accepting it. Keep unexpected behavior as an observation pending a
separate defect decision. Never regenerate expectations from a candidate.

Use an isolated user session with no personal skins or running instance.
Verify process, executable location, settings root and workload identity
before driving it. Abort ambiguous routing. Exercise lifecycle errors and
clean up only the owned process and working files. Keep raw captures local.

### Compare equivalent work

Measure the same binaries used for behavior checks. Keep settings, test
inclusion, display scale, rendering mode, visibility, power policy and
background load comparable. Keep tracing and screenshots outside the timed
window. Retain lightweight workload counts to catch stalled updates.
Run a no-skin control and the visible fixture separately. Checkpoint behavior
on both sides of the timed window. Report process CPU milliseconds per
elapsed second using user plus kernel CPU deltas and a monotonic clock.

Sample process private bytes and total working set bytes separately for
the same owned PID. The first tracks private committed memory and the
second tracks resident pages, including shared pages. Never sum them.
Record the counter source, units, monotonic timestamps and actual cadence.
Pilot at one read per second from the external observer. Check observer
cost with sampling enabled and disabled before freezing the cadence.
Keep raw readings, report each window's median and sampled maximum in
bytes, and label any MiB conversion. The maximum is limited by sampling.
Use medians for paired memory comparisons. Exclude warmup and reject
missing or failed reads according to a declared coverage rule. A failed
read must never become a zero. Track the same process lifetime throughout.

Start with a 15-second warmup and five paired 60-second samples per condition,
alternating order to expose drift. These are pilot settings. Freeze the final
protocol before comparing code changes. Preserve all raw samples and reasons
for rejection. Summarize signed paired differences (candidate minus reference)
with median and range. Use the largest absolute paired control difference
as an initial noise floor per metric and condition. A candidate run with inconsistent
direction or a median inside that floor is inconclusive. Recalibrate if the
machine or protocol changes. This is a screening rule, not statistical proof.

Report each metric and condition separately. Common identity, behavior or
lifecycle failure disqualifies the comparison. Missing memory evidence
leaves that metric inconclusive and blocks an overall improvement claim.
Report any opposing changes together, including lower CPU with higher
memory. Never collapse a trade-off into one score. Broader workload,
frame pacing and foreground tests follow in the [roadmap](../../../Docs/Roadmap.md).

## Risks / Trade-offs

- Timer jitter can misalign comparisons. Compare logical event order at
  controlled boundaries and report wall time separately.
- Expensive logging can dominate a small fixture. Verify that the timed
  workload still performs its actions without continuous capture.
- A VM or remote session may change graphics behavior. Record the session
  type and reserve desktop graphics claims for representative physical runs.
- One bar can be below timer resolution. Report that limit. Repeating a fixed
  group of bars requires a newly identified workload and its own control.

## Migration Plan

Deliver the fixture and comparison procedure separately from production code.
A failing control blocks performance claims. Removing the test-only additions
leaves installed Rainmeter and user settings unchanged.
