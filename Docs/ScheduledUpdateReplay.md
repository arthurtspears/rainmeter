# Scheduled update replay and comparison (Task 2.2)

The pristine original native engine completed a new replay on the standard
GitHub-hosted disposable Windows desktop. Capture, comparison, all offline
controls, native tests and isolation gates passed on attempt 1. The
[Task 2.1 reference](ScheduledUpdateBaseline.md) is unchanged and remains
the oracle; the [fresh sanitized evidence](../Tests/NativeBaseline/replay-result.json)
is actual output recorded separately, not replacement expectations.

Administrator review subsequently identified an offline duplicate-property
false PASS at the first candidate. The first run below remains historical
evidence at its original controller; it is not qualification of the repaired
decoder. See [Repair 01](#repair-01-duplicate-json-properties) for the
renewed evidence.

## Original identities and observed result

| Identity | Commit | Tree |
| --- | --- | --- |
| Promoted fork master | `a353f4802679cdf16b724cad877fa6101b47225f` | `fd3cc813b99926a518dc3aa203f6440e704081ce` |
| Dispatch | `0767d6a4c6888bdbf3380f71da7c7333222f546d` | `99642e61cc3e3cfb44f0f813e660b70ab79e9834` |
| Original native engine | `638f0309b20c44c1117e9646c9e60d75627cfcb4` | `63dfd7ea0af39a13e6444c96f50c832eabe5e1bb` |
| Replay qualification controller | `63fec76610c17399c6df10f46e5bb25f90a5d5dc` | `56c622149a795483cbe0773658f9060b63c0829c` |

- [Fresh qualification run 53268156900, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53268156900),
  [job 164962305749](https://github.com/arthurtspears/rainmeter/actions/runs/53268156900/job/164962305749):
  actual controller/tree, pristine native checkout, parser/compile, repeated
  desktop/profile, offline controls, clean native build and all 200 tests,
  fresh capture and frozen comparison passed.
- [Exact temporary qualification workflow](https://github.com/arthurtspears/rainmeter/blob/63fec76610c17399c6df10f46e5bb25f90a5d5dc/.github/workflows/native-baseline-2-2.yml)
  and [tested assets](https://github.com/arthurtspears/rainmeter/tree/63fec76610c17399c6df10f46e5bb25f90a5d5dc/Tests/NativeBaseline).
  The workflow is removed from the final candidate. All eleven tested asset
  hashes are recorded in the fresh evidence and matched to the final assets.
- [Separate inherited controller CI](https://github.com/arthurtspears/rainmeter/actions/runs/53268156837/job/164962305434):
  200/200 PASS on the controller, not the fresh native reference build.
- [Promoted Task 2.1 PR](https://github.com/arthurtspears/rainmeter/pull/4)
  and [original characterization run](https://github.com/arthurtspears/rainmeter/actions/runs/53214964853/job/164792183317).
  [Master CI](https://github.com/arthurtspears/rainmeter/actions/runs/53224941378)
  and [dispatch CI](https://github.com/arthurtspears/rainmeter/actions/runs/53225361107)
  passed 200/200 at their actual stated commits.

The fresh run used Windows Server 2025 Datacenter 10.0.26100 x64,
image win25-vs2026 20261213.340.1, PowerShell Core 7.6.11 and Node
22.24.0. The actual desktop gate observed active WTS console protocol
0, nonzero session, interactive visible WinSta0 and matching Default
input desktop, verified hidden self-window enumeration and clean loaded
non-special profile. Two subsequent console/profile checks within
the unchanged capture passed. The native build used VS 2026 Enterprise
18.0, developer command 18.13.0, MSVC 14.52.37025, v145, SDK 10.0.26100.0,
.NET Framework 4.7.1 targeting pack, cl 19.52.37032.0, MSBuild
18.13.1.56102, dumpbin 14.52.37032.0 and VSTest 18.0.12403.143.
Release x64 5.0.1.0 unofficial, build date 2027-01-02 UTC runner date,
tests enabled; expected Version.h change only. Five dependency scans
passed; 200/200 combined, 144/144 Common and 56/56 Library separately,
no fail or skip. No build products retained.

| File | SHA-256 |
| --- | --- |
| Rainmeter.exe (fresh build/staged/loaded) | `FCBEC7CB73376DCD752C527F4745DA912E4E353766728FA47233B574A7645302` |
| Rainmeter.dll (fresh build/staged/loaded) | `6BB23E9DED296340CF98E95F2B2CFDE169A186FB1D04364F1CC80BB5C94780A3` |
| Common_Test.dll | `24F11B08C56FD59CED65FD144E8681EA74C19713D3190A014F28C52485D32D62` |
| English 1033.rmlang | `D3FA5D18BFA1D90E0663AA357EBBC498D2363B371916129CDEB2B42FFCC15A34` |
| Frozen reference.json | `4dda93b20813942935665d71c22eaef5241d9f2a3a7cffdc744bc1578c9e9e52` |
| Frozen Fixture/Scheduled.ini | `c81477f6bed76c39ec7df93d70460586f7cfac19fa643596a9ff569906ec0325` |
| Frozen inputs.json | `6c90ee2db5d386454816bc44a219212ca8a57bc2a5d0196bd123fc5785a74fa6` |

The executable and DLL fresh hashes are not required to equal the
original 2.1 build hashes. Both matched at native build, staging and
actual process image and loaded module. The unchanged observer verified
the exact private settings and launch ownership and sampled the two
visible fixture rows at (64,64) with 224x84 geometry, 96 DPI and
1024x768 display; HardwareAcceleration=0 per settings. Each actual
green width and yellow action count exactly matched the approved reference
(no pixel tolerance needed this run). All 81 actual records were recovered
from RM22_RECORD lines and compared independently to the frozen JSON.
The only field differences were the permitted quiet observations at
position 80: durationMs 4616 to 4617; samples 37 to 38. All callbacks,
commands, visual rows, intermediate values, boundaries and removal
records matched exactly. The original quiet record was not overwritten.

| Gate | Actual result |
| --- | --- |
| Capture | PASS, child exit 0, all completion/identity/desktop checks true |
| Ordered reference comparison | PASS, 81 records, 61 callbacks, 14 visuals |
| Removal | Window destroyed, tray query null, process alive, close boundary 78 |
| Quiet | 4617 ms, 38 actual polls, zero callbacks, process alive |
| Exit and protection | Ordinary targeted exit, no process/windows remaining; protected paths/keys unchanged; semantic settings and staged inventory PASS |
| Offline controls | 11/11 local Node 24.24.0 and 11/11 hosted Node 22.24.0, all expected failures localized |

The job's actual RM22_IDENTITY, RM22_RESULT, RM22_RECORD and offline
RM22_CONTROL objects were retained in replay-result.json. The nine
printed synthetic diagnostic objects are distinguished from live
records; all eleven test outcomes are in the job log. No failed live
attempt, forced cleanup or unexpected native divergence occurred.

## Procedure

The offline comparator uses only the built-in Node modules from the existing
planning toolchain (Node >=20.19; no npm install, packages or native runtime
dependency). From the fork root:

```text
node --test Tests/NativeBaseline/compare-replay.test.mjs Tests/NativeBaseline/replay-evidence.test.mjs
node Tests/NativeBaseline/compare-replay.mjs <file-containing-sanitized-record-array.json>
```

The second command accepts an array of records, not the surrounding metadata
object. It checks the three frozen file hashes before reading expectations.
It emits one JSON result; exit 0 = behavior match, 1 = divergence, 2 =
invalid/incomplete evidence. An offline match does not certify live capture.
Both ingestion paths now reject duplicate decoded property names before
whole-object JSON decoding. Offline duplicate evidence returns exit 2 with
DUPLICATE_JSON_PROPERTY and its one-based record position, and can retain a
separate earlierDivergence from a complete valid prefix. A malformed live
marker still fails capture and retains any earlier valid behavioral difference.

The desktop replay uses [the 2.1 observer](../Tests/NativeBaseline/Capture-ScheduledUpdate.ps1)
unchanged, including the profile monitors, process/window ownership,
targeted transport, real pixel decoder, ordinary-exit and semantic settings
gates. [The replay wrapper](../Tests/NativeBaseline/replay-scheduled.mjs)
runs only in the authorized GitHub-hosted Windows x64 runner context.
Use the exact tested temporary repair workflow (linked in Repair 01) on the assigned fork
branch; do not run the observer on a personal machine or existing profile.
The controller and native checkouts are separate, and the native checkout
is pristine before build (no cache or BuildOut). The workflow performs the
prior qualification build, dependency scans and combined and separate tests
before invoking the wrapper:

```powershell
node ./Tests/NativeBaseline/replay-scheduled.mjs (Join-Path $env:GITHUB_WORKSPACE 'native-reference')
if ($LASTEXITCODE -ne 0) { throw "Scheduled replay failed: $LASTEXITCODE" }
```

The wrapper checks exact native HEAD and tree, the expected generated
Version.h-only checkout change, frozen asset hashes and fresh build hashes.
The child is invoked without a shell using explicit arguments. Raw stdout
and stderr go to separate unique runner-local files, not public output.
The bounded parser reads RM21_RECORD lines in observed order, requires flat
known typed fields and sequential numbering, rejects malformed or duplicate
keys, and emits only validated RM22_RECORD objects plus a structured
RM22_RESULT. It preserves a valid discrepant prefix if the observer exits
nonzero. Capture completion requires successful child exit, two repeated
console/profile checks, staged/loaded EXE and DLL hashes matching the fresh
build, fixture and inputs matching the frozen hashes, language resource hash,
and ordered ownership, exit, protected scope, semantic settings and final
success markers. The separate build/test and desktop steps must also pass.
A matching trace with missing completion evidence fails qualification.

The workflow has the same immutable checkout action, read-only contents,
nonpersisted credentials, 45-minute timeout, no added secret/cache/upload,
and exact branch and repository guard as the prior qualification. No
permanent CI workflow change is proposed. The original observer enforces
bounded waits, and the hosted job supplies the outer deadline. The wrapper
does not send commands or kill a process independently of the observer.
The runner's provider teardown owns the isolated scratch.

## Comparison contract and source reconciliation

[compare-replay.mjs](../Tests/NativeBaseline/compare-replay.mjs) separates
record validation from ordered comparison. The 81-position accepted stream
(61 callbacks, 14 visuals, four commands, removal and quiet) is read from
the unchanged approved [reference](../Tests/NativeBaseline/reference.json).
No expected events are synthesized from code or the fresh run. Sequence,
phase, event, logical tick, step, fast/slow and action counts are exact.
Unknown fields, unsupported shapes, invalid sequence, and broken visual or
close boundary links fail. Keep duplicates and intermediate values.
Each visual correlates to its actual prior Skin.update, before any next
Skin.update; removal correlates to the close callback. No sorting, dropping
or resynchronization permits a match. The first difference stops comparison;
one-event lookahead only classifies missing, extra or reversed actions and
does not adjust the comparison. Error records include the expected and
observed positions, phase, tick/boundary, field and values (null for absence
or unsafe malformed text). The result distinguishes DIVERGENCE from
INVALID_EVIDENCE, and independently reports capture success or failure.

The green bar uses the 2.1 documented one-pixel tolerance; yellow decoded
actions and width are exact, including unchanged green fill. All observed
geometry, display dimensions, DPI and settling fields are exact. The
capture itself verifies actual pixel ownership and two settled samples;
geometry alone is insufficient (history c74c1a5). Exact 4500 ms minimum
quiet interval, positive polling count, process alive and zero callbacks
are required; elapsed milliseconds and polls are retained, not normalized
or compared for equality. Build hashes and run identities are separate
from behavioral equality.

See [the 2.1 source reconciliation](ScheduledUpdateBaseline.md):
Skin::Update invokes successful measure update before change, and
MeterBar::Update can report success despite repeated relative value.
Measure::DoChangeAction initializes its previous value before emitting a
change. The native tick continues across refresh, while authored counters
reset; Fast sees Slow=0 at ticks 1 and 8. The close callback belongs after
unload command, but no callback belongs after completed removal. Comparing
only final values, tick cadence or bar geometry would omit these contracts.

## Test-first controls

The initial comparison seam returned PASS without detecting behavioral
differences. With the seven initial focused tests present, the actual
Node 24.24.0 run exited 1 and all seven failed (the five mutation assertions
expected DIVERGENCE, the passing-timing assertion lacked the expected
counts, and the incomplete-evidence assertion expected INVALID_EVIDENCE).
Implementing ordered validation changed those tests to 7/7 PASS. The
broader evidence and CLI tests initially exposed a test-only cleanup
mistake (rmSync on the unique empty directory); corrected to rmdirSync,
then 11/11 passed. The final controls run on both local Linux and the
qualified hosted Windows Node runtime. No mutation enters the actual native
engine or changes the reference. Each operates on an independent copy;
deletion/insertion/reorder reassign sequence and preserve actual referenced
boundary targets, so a mere numbering error cannot satisfy the assertion.

| Control | Observed localized result (asserted) |
| --- | --- |
| Remove unchanged-fill Bar.update | MISSING_EVENT, scheduled-initial, position 9, tick 2, expected Bar.update, absent; next observed Skin.update |
| Swap Fast.update and Fast.change | REORDERED_EVENT, scheduled-initial, position 17, tick 4, expected Fast.update, observed Fast.change |
| Wrong visible counter with correct green bar and callbacks | FIELD_MISMATCH, position 11, tick 2, boundary 10, counterPixels expected 32 observed 16; mutated visibleActions 2 to 1 |
| Extra callback after confirmed removal | EXTRA_EVENT, quiet, position 80, tick 14, removal boundary 79, expected absent observed Skin.update, even though quiet summary claims zero |
| Wrong bar with correct counter | FIELD_MISMATCH, position 11, tick 2, boundary 10, barPixels 40 vs 42 |
| Valid timing and one-pixel variation | PASS, 4700 ms, 31 polls, 41 green pixels at position 11 |
| Truncated stream | INVALID_EVIDENCE, expected command.quit at position 81, actual absent |
| Malformed counter type | INVALID_EVIDENCE, position 11, counterPixels |
| Completion and identity guards | Failed child, missing completion markers, wrong staged hash cannot qualify a matching stream |
| Failed observer after emitting wrong visual | DIVERGENCE retained at position 11; capture FAIL |
| Invalid marker, sequence, boundary and quiet checks | INVALID_EVIDENCE |
| Offline CLI | Actual exit 0, 1 and 2 |

The first four mutation assertions use the same comparator as the live
replay. [Focused tests](../Tests/NativeBaseline/compare-replay.test.mjs)
and [evidence/CLI controls](../Tests/NativeBaseline/replay-evidence.test.mjs)
are kept separately from live orchestration. The evidence controls use
synthetic protocol messages solely to test gates, never as native evidence.

## Limits

This is a one-workload behavioral reference and replay on one qualified
software rendering configuration and 96 DPI primary display. Two sampled
interior rows are not proof of entire frames or arbitrary display/device
behavior. The 2.1 observer monitors named paths and keys, not all system
I/O; settings are compared semantically, not byte-for-byte. The observer
logs and pixel sampling perturb execution; quiet timing is lifecycle
evidence only. There is no performance metric or speedup claim. General
lifecycle fault injection, timeout and cleanup recovery are Task 2.3,
not included here. Independent Administrator review and owner promotion
authorization remain separate from Specialist self-review.


## Repair 01 - duplicate JSON properties

The [Administrator repair order](../openspec/changes/establish-native-performance-baseline/work-orders/2.2/repair-01.yaml)
was incorporated by fast-forward to its exact dispatch commit
`cebd0a7f4a6904e81b5fc208177f2814817280b6`, directly after reviewed candidate
`07bd167e6ec92e2c8a75bc10705f5e10130bd6b3`. Independent review verified the
original actual live evidence, all 81 records, nine control objects, eleven
asset hashes, native CI and planning checks. The blocking finding was that
offline JSON.parse silently kept the final value of a repeated property.
Inserting raw duplicate text (not serializing a duplicate object) into the
previous actual replay produced a false PASS despite an earlier wrong value.

Local RED: Node 24.24.0, unchanged comparator, 13/16 tests passed, three
failed with exit 1. The literal and escaped alias mutations at position 7
and an identical duplicate at position 80 each incorrectly returned
PASS/0. A sole wrong value still returned DIVERGENCE/1, and valid escaped
names passed. Local GREEN: 18/18, exit 0. Two additional tests exercise
mixed invalid evidence/earlier divergence, and object scope, escaped
delimiters, nested duplicates and private diagnostic content.

The shared [strict JSON decoder](../Tests/NativeBaseline/strict-json.mjs)
scans bounded raw input before whole-document JSON.parse, consumes entire
strings with escaped delimiters, and decodes names into a separate set per
object. JSON.parse still validates grammar. Valid repeated field names
across records are legal. No raw duplicate name or input is printed.
The offline CLI reports INVALID_EVIDENCE even when an earlier valid
prefix differs, retaining that difference separately. The live capture
preserves its existing contract: an observed divergence remains exit 1,
with capture FAIL when a later marker is malformed. Neither can pass as
valid capture. No native, original observer, or frozen fixture changes.

| Repair control | Local observed outcome |
| --- | --- |
| Literal conflicting barPixels at record 7 | INVALID_EVIDENCE / 2, DUPLICATE_JSON_PROPERTY, position 7 |
| Escaped conflicting alias at record 7 | INVALID_EVIDENCE / 2, DUPLICATE_JSON_PROPERTY, position 7 |
| Identical duplicate samples at record 80 | INVALID_EVIDENCE / 2, DUPLICATE_JSON_PROPERTY, position 80 |
| Unique escaped property, fields repeated across records | PASS / 0, 81 records |
| Unmasked wrong bar at record 7 | DIVERGENCE / 1, FIELD_MISMATCH, barPixels 40 vs 150 |
| Malformed JSON syntax | INVALID_EVIDENCE / 2 |
| Earlier wrong bar and later duplicate | INVALID_EVIDENCE / 2 at 80, earlierDivergence at 7 |
| Nested escaped private-name duplicate | INVALID_EVIDENCE / 2, position 2, no raw name |
| Escaped duplicate in live marker | INVALID_EVIDENCE / 2, capture FAIL, MALFORMED_MARKER at 7 |
| Live wrong bar then malformed marker | DIVERGENCE / 1 at 7, capture FAIL, parseFailureAt 80 |

### Renewed hosted qualification

- Controller `97ec8eb51d61e3f47ac769a557e1b5ec7a29d607`, tree
  `97a0de1f3422fd659cc81f0ad88313a2b4581461`.
- [Run 53275792479, job 164986778491, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53275792479/job/164986778491):
  all steps PASS, including the fresh original native build, desktop
  preflight, parser and C# compilation, controls, capture and comparison.
  [Temporary workflow at exact controller](https://github.com/arthurtspears/rainmeter/blob/97ec8eb51d61e3f47ac769a557e1b5ec7a29d607/.github/workflows/native-baseline-2-2-repair-01.yml)
  is removed from the final tree. Same original native commit and tree,
  qualified desktop image, toolchain and build options as the first run.
- [Renewed actual sanitized evidence](../Tests/NativeBaseline/replay-repair-01-result.json)
  includes the fresh identity, environment, 13 asset SHA-256 values,
  all 81 emitted live records, actual comparison and capture result,
  nine original and ten repair-control diagnostics (hosted Node 22.24.0),
  and local RED/GREEN outcomes. No raw observer log is retained.
- Native build: 5 dependency scans, combined 200/200, separate Common
  144/144 and Library 56/56, zero failed or skipped. All 18 hosted tests
  passed. The nine original diagnostic objects are identical to the first
  run; all ten renewed repair control objects were observed in the job log.
- Actual capture PASS, child exit 0, completion, desktop, identity,
  and semantic settings/protected scope gates PASS. Staged and loaded
  executable and DLL hashes matched the fresh binary hashes. Neither is
  required to match the prior build's binary hash.
- Independent field-by-field readback reproduced the live comparison:
  81 records, 61 callbacks, 14 visuals. Exactly one field differed from the
  frozen reference: at position 80, durationMs 4616 to 4607. Both record
  37 samples; all other fields, including all visible widths, match
  exactly. Process alive, zero callbacks during quiet, ordinary targeted
  exit and cleanup PASS. The repaired offline CLI independently accepted
  the actual array (exit 0). No unexpected live observation or failed live
  qualification attempt.
- All 13 tested file hashes were independently matched to the controller
  and candidate bytes. The three frozen inputs and original observer,
  including the historical replay JSON, are unchanged. Original live
  evidence is not overwritten.

| Fresh file | SHA-256 |
| --- | --- |
| Rainmeter.exe | `17A7594C0D6E518DDC3B8788E59F86D8AEA48496A9E9A74A34B0612FC4C980F1` |
| Rainmeter.dll | `84BE577671446D721284FC41C30C250FD62D8045256DD56B03F87E05EFE02B5F` |
| Common_Test.dll | `BFA76A9D5256DD009CC70C7920EA4204CE397D98D4AC6C1BD1680DE480B0DEA9` |
| English 1033.rmlang | `D3FA5D18BFA1D90E0663AA357EBBC498D2363B371916129CDEB2B42FFCC15A34` |

Inherited [controller push CI](https://github.com/arthurtspears/rainmeter/actions/runs/53275792348/job/164986777643)
and [controller PR CI](https://github.com/arthurtspears/rainmeter/actions/runs/53275796690/job/164986792325)
each passed 200/200. The latter checked synthetic merge
`51f57646b3ca5b8f9b6d2ffeedcde86c3e076871`, tree
`1ec0ed8c7f792faa7e03caa1fd1aaf43d53a0498`, with parents advanced
master and controller. While the repair ran, owner-promoted planning
PR #6 advanced master to `db31a4462a7ad565203e72acaf10217dfd7e62bd`,
tree `cdb9180aa4c5e05d2ffe8a84514e6f4308a2830e`. Its
[master CI](https://github.com/arthurtspears/rainmeter/actions/runs/53275158917/job/164984785354)
passed 200/200. The compatible master update is merged into the Specialist
branch; new planning is preserved, with no work on subsequent tasks or
changes to PR #6. No exercised asset or native source changed. The final
branch and PR CI identities are bound in the existing PR #5 body.
