# Scheduled update reference (Task 2.1)

The original, unmodified native engine completed the scheduled-update
characterization on 2027-01-01. This is a behavioral reference, not a
replay comparator, benchmark, optimization, or skin compatibility claim.

## Reproduction inputs and evidence

- [Authored skin](../Tests/NativeBaseline/Fixture/Scheduled.ini),
  [deterministic input manifest](../Tests/NativeBaseline/inputs.json),
  [capture procedure](../Tests/NativeBaseline/Capture-ScheduledUpdate.ps1),
  [desktop gate](../Tests/NativeBaseline/desktop-probe.ps1) and
  [visible row probe](../Tests/NativeBaseline/VisibleProbe.cs).
- [Machine-readable reference](../Tests/NativeBaseline/reference.json):
  all 81 sanitized records emitted by the actual capture in observation
  order (61 callbacks, 14 visual checkpoints, 4 observer commands, one
  removal and one quiet record). The records were read back from the
  qualification job and checked for exact equality against the committed
  JSON records. No expected event trace was generated from source.
- [Full qualification run 53214964853, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53214964853),
  [job 164792183317](https://github.com/arthurtspears/rainmeter/actions/runs/53214964853/job/164792183317).
  All steps completed successfully.
- [Exact temporary workflow](https://github.com/arthurtspears/rainmeter/blob/eb8d37b0513197dd79d2dcd2609c416e66350bfc/.github/workflows/native-baseline-2-1.yml)
  and [tested fixture/observer revision](https://github.com/arthurtspears/rainmeter/tree/eb8d37b0513197dd79d2dcd2609c416e66350bfc/Tests/NativeBaseline).
  The workflow is removed before review; its Git history makes the
  procedure reproducible. There were no failed positive attempts.
- [Separate inherited controller push build](https://github.com/arthurtspears/rainmeter/actions/runs/53214964734)
  passed. It is not the reference build or behavior evidence.

| Identity | Commit | Tree |
| --- | --- | --- |
| Promoted base | `44fd9d2c49a9d5fda6709635c84ebc62cf380cc5` | `9d106d1959204fc332c79f168ff56210b4d85805` |
| Assigned dispatch | `1030fff93ae46de714f1b3648dd4e457d08dd779` | `c5d5808652c239fa485fd167c9f04aa1c6e0b1f6` |
| Native engine (tested) | `638f0309b20c44c1117e9646c9e60d75627cfcb4` | `63dfd7ea0af39a13e6444c96f50c832eabe5e1bb` |
| Qualification controller | `eb8d37b0513197dd79d2dcd2609c416e66350bfc` | `d4e8e973f5ee3cabd8f957cf49060ca23d7adb44` |

The run requalified the [native build](NativeBaseline.md) and
[disposable desktop](DisposableDesktop.md) procedures in the same
standard hosted Windows x64 job. Fresh VM, no personal profile reused;
actual WTS Active console session (state 0, protocol 0), nonzero session,
visible interactive WinSta0/Default and matching input desktop.
The observer created, enumerated (including hidden windows), verified
ownership and destroyed its own hidden window. The current loaded
non-special profile contained actual known folders without reparse
redirection; all Rainmeter paths, association keys, processes and
windows were initially absent. The gate passed before native build,
before staging and immediately before monitored launch.

| Effective environment | Observed |
| --- | --- |
| Runner | `windows-2025-vs2026`, image `win25-vs2026` version `20261213.340.1` |
| OS and shell | Windows Server 2025 Datacenter 10.0.26100 x64, PowerShell Core 7.6.11 |
| VS/MSVC | VS 2026 Enterprise 18.0, developer command 18.13.0, MSVC 14.52.37025, evaluated v145 |
| SDK | 10.0.26100.0; x64 include and library confirmed |
| Tool versions | cl 19.52.37032.0, MSBuild 18.13.1.56102, dumpbin 14.52.37032.0, VSTest 18.0.12403.143 |
| Targeting pack | .NET Framework 4.7.1 present |
| Display | Primary 1024 x 768, 96 DPI window, 100% zoom, fixture origin (64,64), size 224 x 84 |
| Rendering | Portable HardwareAcceleration=0 (software path selected by the native startup setting); no independent device telemetry |

A separate pristine source checkout had no BuildOut before the build.
The exact pinned build child used Release x64, unofficial 5.0.1.0,
IncludeTests, CI=true and native SHA override scoped to the child.
Generated Version.h had the matching immutable SHA and build date
2027-01-01; it was the only tracked change in the native checkout.
Five populated DLL/EXE dependency scans passed with no MSVCP or
VCRUNTIME DLLs. The combined test command passed 200/200, and separate
TRX counters confirmed Common 144/144 and Library 56/56, no fail or skip.

| Tested or staged input | SHA-256 |
| --- | --- |
| Rainmeter.exe | `CF1B020A9341ABFBF153D02CB5A09E007C70F2F88AA07D30C942CCC75262B71B` |
| Rainmeter.dll | `72877D5BAB42EE685F1AB6AB763B6ABE56BF057977994071C73FB49AA411D0CE` |
| Common_Test.dll | `FEF94EB58920D7966B888446B6E7DDB3575DCF9698E8C8DEBED1B750586BB0B6` |
| Languages/1033.rmlang | `D3FA5D18BFA1D90E0663AA357EBBC498D2363B371916129CDEB2B42FFCC15A34` |
| Fixture/Scheduled.ini | `C81477F6BED76C39EC7DF93D70460586F7CFAC19FA643596A9FF569906EC0325` |
| inputs.json | `6C90EE2DB5D386454816BC44A219212CA8A57BC2A5D0196BD123FC5785A74FA6` |

Both binaries matched at build output, stage and actual process image
and loaded DLL. The source and staged fixture hashes matched; the
staged fixture and data remained unchanged at exit. Hashes identify
this build, not binaries from a prior disposable VM.

## Workload and observation protocol

Use only the authorized fresh, isolated hosted Windows x64 desktop, not
a regular machine or an existing Rainmeter instance. The exact workflow
links above contain the tested controller and one-shot build script.
Its only trigger is the assigned fork branch push, exact action pin,
read-only contents permission, nonpersisted credentials, 45-minute
timeout, separate native/control checkouts, no cache or artifact upload.
The final candidate does not install a permanent CI workflow.

The controller calls the desktop gate, checks actual PowerShell parser
results and compiles the C# pixel probe before building. After the pinned
native build and both tests, from the controller checkout in the same
runner job it executes:

```powershell
pwsh -NoProfile -NonInteractive -File ./Tests/NativeBaseline/Capture-ScheduledUpdate.ps1 -NativeRoot (Join-Path $env:GITHUB_WORKSPACE 'native-reference')
```

The script stages tested EXE/DLL in a unique empty local directory under
the runner temporary root, outside every registered user profile, checks
ancestors for reparse points, generates English runtime resource via the
pinned Build/GenerateLanguages.ps1, and stages exactly the authored skin
as Skins/RainMeasureScheduled/Scheduled.ini. No layouts or third-party
plugins are copied. Settings are UTF-16 LE BOM. Actual roots are private;
`SkinPath` below is an absolute existing path, not an expansion expression.
The full tested settings are:

```ini
[Rainmeter]
SkinPath=<root>\Skins
Language=1033
Logging=1
DisableAutoUpdate=1
HardwareAcceleration=0
[RainMeasureScheduled]
Active=0
WindowX=64
WindowY=64
AnchorX=0
AnchorY=0
AlwaysOnTop=1
OnHover=0
Draggable=0
SnapEdges=0
ClickThrough=0
KeepOnScreen=1
SavePosition=1
StartHidden=0
AutoSelectScreen=0
Zoom=100
AlphaValue=255
FadeDuration=0
```

Rainmeter.data contains only [Rainmeter]. The launched full EXE path
has no arguments, working directory is the private stage. Actual
startup log paths, native commit prefix and chosen English language
were checked. The observer retains and revalidates the process handle,
creation time, PID, session, image and module paths, unique hidden
control and tray windows, and exact config query versus the unique
enumerated skin window. The initial tray query returns null; commands
are sent to the verified control HWND by bounded WM_COPYDATA (dwData=1)
only. There is no second/global Rainmeter.exe invocation. An ambiguous
recipient, modal window or failed transport invalidates a run.

The local fixture uses only built-in Calc, Bar and Image meters and
narrow local !Log/!SetVariable actions. The input is determined by
the authored Step variable, initialized at zero and advanced after
each skin update callback; Fast is 75 only at steps 3 and 4, otherwise
25. Slow samples Fast with UpdateDivider=2. Fast, Tick (native Counter)
and Bar have divider 1. Startup/refresh forced initialization update
is distinct from the six subsequent 2-second scheduled steps:
25, 25, 75, 75, 25, 25. No explicit !Update, !UpdateMeasure, !UpdateMeter
or !Redraw drives the schedule. The observer waits for actual Skin
update records, then samples before the next boundary. At the final
checkpoint it explicitly sends !Refresh "RainMeasureScheduled",
waits for the observed refresh callback following the refresh update,
and repeats the sequence. It then sends !DeactivateConfig
"RainMeasureScheduled", not !Quit, and verifies removal while the
process is still alive. A later targeted !Quit ends the isolated process.

The yellow counter row's width grows 16 pixels per actual !SetVariable
Actions triggered by Bar's OnUpdateAction. CountMark follows Bar in
meter order and dynamically rereads the width before redraw. It is
not derived from Step, input, native Counter or elapsed time. The
constant frame and dark tracks establish identical geometry; the green
160-pixel bar covers 0-100. The two actual desktop rows are sampled
from (16,25) and (16,57) relative to the verified window. The C# observer
switches the thread to per-monitor DPI awareness, requires 96 DPI,
224x84 and fully on primary display, checks WindowFromPoint for each
sampled point before and after capture, and captures only each
160x1 row with screen DC BitBlt (SRCCOPY|CAPTUREBLT for layered windows).
Pixels are decoded independently of logs: contiguous fill then dark
track, RGB tolerance 3 per component, whole 16-pixel counter units.
The observer requires two equal samples 120 ms apart with unchanged
bounds and same latest callback boundary; bar fill must agree within
one pixel and visible actions must equal observed action count.
Unknown color, obstruction, malformed marker, missing boundary,
extra/missed step or disagreement is a failed capture, not a fabricated
reference. No raw pixels or screenshots are published.

Timeouts: 30 seconds for inactive initialization, 2 seconds per
message, 7 seconds per callback/removal wait, 1.35 seconds to settle
a checkpoint, 4.5 seconds minimum quiet interval, 15 seconds for
ordinary quit, 1.5 seconds after exit for protection notification
drain. The exact 2.1 observer is scoped to this workload and does
not run a replay comparator or a fault-injection campaign.

## Observed callbacks and rendered checkpoints

The reference file is the authoritative ordered observation record.
The table below is a readable summary of that file, not a generated
expected sequence. F and S mean Fast and Slow, B is Bar, K is Skin;
u and c denote update and change, r is refresh. Each sequence includes
the actual native tick (first activation / post-refresh), effective
Fast, Slow after all due measures, exact callback order, and measured
green/yellow rows.

| Logical step | Native ticks | Fast | Slow | Callback order in each pass | Green px | Yellow px | Visible actions |
| ---: | --- | ---: | ---: | --- | ---: | ---: | ---: |
| 0 (init/refresh) | 1 / 8 | 25 | 25 | Fu, Su, Bu, Ku, Kr | 40 | 16 | 1 |
| 1 | 2 / 9 | 25 | 25 | Fu, Bu, Ku | 40 | 32 | 2 |
| 2 | 3 / 10 | 25 | 25 | Fu, Su, Bu, Ku | 40 | 48 | 3 |
| 3 | 4 / 11 | 75 | 25 | Fu, Fc, Bu, Ku | 120 | 64 | 4 |
| 4 | 5 / 12 | 75 | 75 | Fu, Su, Sc, Bu, Ku | 120 | 80 | 5 |
| 5 | 6 / 13 | 25 | 75 | Fu, Fc, Bu, Ku | 40 | 96 | 6 |
| 6 | 7 / 14 | 25 | 25 | Fu, Su, Sc, Bu, Ku | 40 | 112 | 7 |

Both passes actually produced this phase-relative sequence. Native ticks
continued through 1-14; they did not reset at refresh. In contrast Step
and Actions reset when fixture variables were read anew. The Fast update
markers at ticks 1 and 8 contain Slow=0 before Slow's update; the later
Slow, Bar and Skin markers show Slow=25. These intermediate states
and the OnRefreshAction Step=1 after the initialization update are
preserved in the reference, not normalized to completed-step values.
The first assignment has no change callback. Fast changes at ticks
4, 6, 11, 13; Slow changes at 5, 7, 12, 14. There were 14 Fast
updates, 8 Slow updates, 14 Bar updates, 14 Skin updates, 4 Fast
changes, 4 Slow changes, 2 refresh callbacks and one close callback.

**Repeated fill does not mean skipped work.** At steps 0, 1, 2 the
actual green run stayed at 40 pixels as the yellow width increased
16, 32, 48. At steps 3 and 4 green stayed at 120 pixels while yellow
increased 64 to 80. The separate rendered counter corroborates the
Bar action even when the visible data is unchanged. Both the initial
and post-refresh sequences exhibited this behavior.

Unload command record 77 was followed by the sole close callback
record 78 (tick 14, Step=7, Actions=7). Record 79 confirms destruction
of the previous skin HWND, no matching window, successful null tray
query and process still alive. Record 80 observes 4,616 ms of quiet
over 37 samples, spanning more than two 2-second timer opportunities,
with zero callbacks. Record 81 requests the ordinary targeted quit.
The run separately verified actual exit code zero, disappearance of
all owned/relevant windows and no remaining Rainmeter process.
No late callbacks or missing checkpoints were observed.

## Reconciliation with original source

The architectural check from [Architecture.md](Architecture.md) and
history c74c1a541f8d1907567f480519043184d384aa76 informed the pixel
probe. That change separates window bounds changes from deferred redraw
when hidden or covered: geometry and a callback alone are not frame
evidence. This run observed the actual visible, owned fixture rows.

- [Skin.cpp](../Library/Skin.cpp), TIMER_METER and Skin::Update,
  increment the native update counter, update measures in order,
  run DoUpdateAction before DoChangeAction, then update meters,
  consider redraw, run PostUpdate and the skin update action.
  The observed F/S/B/K order and fast/slow change positions agree.
- [Section.cpp](../Library/Section.cpp) resets and advances section
  update counters; [Measure.cpp](../Library/Measure.cpp) initializes
  old value for the first change observation rather than emitting an
  initial change callback. Slow due steps 0,2,4,6 in both passes match
  these mechanisms, rather than the parity of the global tick.
- [MeterBar.cpp](../Library/MeterBar.cpp) returns successful meter
  update for its bound measure even when relative value repeats. The
  Bar action and independently decoded yellow counter show why skipping
  that action on an unchanged green fill would change observable behavior.
- Skin::ReadSkin initializes meters including a separate sizing pass
  without the normal action dispatch, then Refresh runs a callback-bearing
  update before its OnRefreshAction. [MeasureCalc.cpp](../Library/MeasureCalc.cpp)
  obtains Counter from Skin::GetUpdateCounter. The observed one set of
  callbacks per initializer, continued native counter, reset authored
  variables, and refresh callback after Skin update agree.
- Rainmeter::DeactivateSkin in [Rainmeter.cpp](../Library/Rainmeter.cpp)
  writes the inactive setting and removes the managed skin; Skin::Deactivate
  hides and defers destruction on TIMER_DEACTIVATE. The destructor invokes
  OnCloseAction before disposing the window. The observed close followed
  by old HWND destruction and a quiet interval corroborates this order.
  The null tray query alone would not establish completed unload.

No unexpected native divergence was observed in the captured scope.
The source explains the observations; it did not supply their ordering
or replace their measured values. This is Specialist self-review;
independent Administrator review of the reference is a separate gate.

## Isolation, generated changes and verification limits

The gate and protected-path/registry observers from Task 1.2 were
reused. No existing person's profile was attached. The four absent
Rainmeter paths (roaming, Documents, local and LocalLow) had zero
matching events and watcher errors through exit and the drain.
Two registry parent name notifications remained unsignaled; HKCU
Software/Rainmeter and the .rmskin and Rainmeter.SkinInstaller
association keys were still absent. The scratch transient creation
and deletion control was detected, despite final absence. This is
bounded observation of named Rainmeter state, not system-wide,
process-attributed I/O or all generic Windows cache writes.

The private stage inventory identified only a changed Rainmeter.ini
hash, generated Rainmeter.log and empty Skins/@Vault and
Skins/@Vault/Plugins directories. The observer performed semantic
key-value comparison, not merely a hash check: Active was 0 at
startup, 1 while active, and 0 after unload, with every configured key
unchanged on final readback; data and fixture hashes were unchanged.
Source Logger::SetLogToFile and IniFile::ApplyWriteKey rewrite Logging
and Active stores during lifecycle; exact byte-level differences are
not claimed. No stats file or other staged item was generated.
The original native build's expected Version.h modification and all
build products remained runner-local.

Negative controls passed before launch: wrong native identity, absent
test container, invalid test counts, nonzero native command, wrong
owner, undelivered null query, non-null query when absent was required,
unexpected skin class, nonzero and forced exit, transient scratch
write, noncontiguous fill, unknown pixel color and fractional counter
unit. A known synthetic pixel row decoded correctly. These qualify
the bounded capture guards, not the later Task 2.3 fault campaign.

Pixels are sampled in two interior rows, not every frame or pixel;
the recorded 96 DPI/100% zoom and actual display geometry are part
of the reference. Occlusion is checked at the sampled points and
settling is bounded; the protocol does not prove general behavior
under arbitrary DPI, visibility, workloads, GPU devices or timing.
No performance data or speedup is inferred. Callback logging and
pixel capture intentionally perturb the workload, so they cannot
serve as a timed benchmark.

No failed positive capture or forced Rainmeter cleanup occurred.
The workflow closed successfully; only test-owned scratch and raw
logs remained on the disposable runner for provider teardown, with
no temporary upload. Inherited push CI has its separately authorized
cache/packaging/upload effects. No production, shipped build script,
skin, permanent CI, installer, tag, release or upstream change was made.
