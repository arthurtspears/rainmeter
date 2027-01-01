# Original native Windows x64 qualification

Task 1.1 of [establish-native-performance-baseline](../openspec/changes/establish-native-performance-baseline/tasks.md)
passed on 2027-01-01 using a fresh GitHub-hosted Windows x64 runner. This is
build and native unit-test qualification only, not desktop or performance
qualification.

## Source and evidence

| Identity | Commit | Tree |
| --- | --- | --- |
| Fork master at assignment | `2789fe6cffa1039534712ac541bafba5ed4eb3b8` | `3a5e6f558fd654ea7b5f4c234c58b9eff3b03654` |
| Original native source (tested) | `638f0309b20c44c1117e9646c9e60d75627cfcb4` | `63dfd7ea0af39a13e6444c96f50c832eabe5e1bb` |
| Successful workflow controller | `59bae813c487cce842483ce68016cf88530c5aef` | `0081f0f4423fd1876ccaa69a090a10da1771665d` |

- [Original source](https://github.com/arthurtspears/rainmeter/commit/638f0309b20c44c1117e9646c9e60d75627cfcb4).
- [Successful qualification run, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53184495232)
  and [native job](https://github.com/arthurtspears/rainmeter/actions/runs/53184495232/job/164695533473).
- [Exact temporary qualification workflow](https://github.com/arthurtspears/rainmeter/blob/59bae813c487cce842483ce68016cf88530c5aef/.github/workflows/native-baseline-1-1.yml).
  It used the pinned checkout action, separate reference checkout, no cache,
  no uploads, read-only contents permission, and nonpersisted credentials.
  The workflow is removed from the review candidate.
- [First run, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53184269647)
  stopped before compilation on an assumed C++ test header path. The repaired
  verifier evaluated the actual native test project through MSBuild, and
  required actual build, linkage and test execution with tests enabled.
  No pinned source was changed. The four negative controls (wrong source
  identity, missing container, zero tests and native exit 7) passed in both
  attempts before the positive build.
- The separate inherited build on the successful controller
  [also passed](https://github.com/arthurtspears/rainmeter/actions/runs/53184495228).
  It tested the event checkout, not the immutable source, and used a
  date-based version and normal inherited cache/packaging effects. It is
  not the source of the reference hashes or test counts below.

## Execution environment (observed)

| Component | Effective version or observation |
| --- | --- |
| Runner | GitHub-hosted `windows-2025-vs2026`; image `win25-vs2026`, `20261213.340.1` |
| OS | Microsoft Windows Server 2025 Datacenter, 10.0.26100, x64 |
| PowerShell | Core 7.6.11, x64 |
| Visual Studio | 2026 Enterprise, VS 18.0, developer command 18.13.0 |
| Developer environment | Pinned `Add-VisualStudioBuildToolsToPath -Architecture x64`, discovered VS 18 Enterprise vcvarsall |
| Platform toolset | Evaluated Common_Test project: v145; ExcludeTests=false |
| MSVC | 14.52.37025; cl.exe 19.52.37032.0 |
| Windows SDK | 10.0.26100.0 (effective include and x64 library checked); project selects 10.0 |
| .NET Framework | 4.7.1 targeting mscorlib.dll and FrameworkList.xml present |
| MSBuild | 18.13.1.56102 |
| dumpbin | 14.52.37032.0 |
| VSTest | 18.0.12403.143 |
| Native C++ testing | Actual build and 200 successful native tests prove compile/link and adapter operation; assumed header path was not valid |

## Reproduce

See [development prerequisites](Development.md). In a new disposable,
Windows x64 checkout of the fork at the exact original source above,
verify HEAD, tree, clean status and absent BuildOut. Do not restore objects.
From the checkout root in a dedicated PowerShell child process, run:

```powershell
$ErrorActionPreference = 'Stop'
$nativeCommit = git rev-parse --verify HEAD
if ($LASTEXITCODE -ne 0 -or $nativeCommit -cne '638f0309b20c44c1117e9646c9e60d75627cfcb4') { throw 'Wrong native commit.' }
$nativeTree = git rev-parse 'HEAD^{tree}'
if ($LASTEXITCODE -ne 0 -or $nativeTree -cne '63dfd7ea0af39a13e6444c96f50c832eabe5e1bb') { throw 'Wrong native tree.' }
$pending = git status --porcelain --untracked-files=all
if ($LASTEXITCODE -ne 0 -or $pending -or (Test-Path -LiteralPath './BuildOut')) { throw 'Expected a clean reference checkout.' }
$env:CI = 'true'
$env:GITHUB_SHA = $nativeCommit
pwsh -NoProfile -NonInteractive -File ./Build/Build.ps1 rainmeter 5.0.1.0 -IncludeTests
if ($LASTEXITCODE -ne 0) { throw 'Native build or dependency verification failed.' }
$header = Get-Content -LiteralPath './Version.h'
if ($header -cnotcontains ('#define COMMIT_HASH L"{0}"' -f $nativeCommit) -or $header -cnotcontains '#define UNOFFICIAL_BUILD') { throw 'Generated version metadata mismatch.' }
pwsh -NoProfile -NonInteractive -File ./Build/Build.ps1 test
if ($LASTEXITCODE -ne 0) { throw 'Combined native tests failed.' }
Get-FileHash -Algorithm SHA256 -LiteralPath './BuildOut/Release64/Rainmeter.exe','./BuildOut/Release64/Rainmeter.dll'
git status --short
```

The referenced successful workflow contains the complete verifier, including
its independent dependency scan, negative controls and test counter checks.
It also ran the following commands in the discovered x64 developer
environment, each with its own fresh temporary TRX results directory entry:

```powershell
. ./Build/VisualStudioBuildTools.ps1
Add-VisualStudioBuildToolsToPath -Architecture x64
vstest.console.exe ./BuildOut/Release64/Obj/Common_Test/Common_Test.dll /Platform:x64 '/Logger:trx;LogFileName=Common_Test.trx' "/ResultsDirectory:$env:RUNNER_TEMP"
vstest.console.exe ./BuildOut/Release64/Rainmeter.dll /Platform:x64 '/Logger:trx;LogFileName=Rainmeter.trx' "/ResultsDirectory:$env:RUNNER_TEMP"
```

The build script selected Release x64 with tests included, static runtime,
no OfficialBuild switch (no LTCG/rebuild), and unofficial CI metadata.
Generated Version.h contained FILEVER 5,0,1,0, STRFILEVER "5.0.1.0",
BUILD_DATE 2027-01-01, the original COMMIT_HASH and UNOFFICIAL_BUILD. The
controller SHA was retained separately; only the disposable build child
overrode GITHUB_SHA. Post-build Git status showed exactly the tracked
Version.h modification (including its expected generated CRLF); nothing
generated was staged or returned to the planning checkout.

## Results

The original Build.ps1 build and Verify-RuntimeDependencies returned zero.
The latter enumerates every DLL/EXE recursively within Release64 and invokes
dumpbin /dependents for each. It throws on nonzero dumpbin exit or any
MSVCP/VCRUNTIME DLL name. Independent enumeration of the fresh populated
output checked five DLL/EXE files; all dumpbin calls returned zero and no
disallowed dependency was found. The expected EXE and both test DLLs existed.

| Test container | Total | Executed | Passed | Failed | Skipped |
| --- | ---: | ---: | ---: | ---: | ---: |
| `BuildOut/Release64/Obj/Common_Test/Common_Test.dll` | 144 | 144 | 144 | 0 | 0 |
| `BuildOut/Release64/Rainmeter.dll` | 56 | 56 | 56 | 0 | 0 |
| Unique total | 200 | 200 | 200 | 0 | 0 |

The combined test command returned zero and reported 200/200 passed.
Separate VSTest invocations returned zero; TRX counters and individual
unique passed test IDs confirmed the per-container counts. Counts matched
the TEST_METHOD inventory in the seven Common_Test and six Library
project-linked test source files. Two TextFormat_Test.cpp methods exist in
source but are not included in these projects; they are not represented as
executed or skipped. The corroborative separate runs are not added to the
combined count.

| Output from successful qualification | SHA-256 |
| --- | --- |
| `BuildOut/Release64/Rainmeter.exe` | `5ED2A971D328C3C8BB35F0A1CA49F851C77544FBBB32769AE9D7C3D0E258FDE5` |
| `BuildOut/Release64/Rainmeter.dll` | `16CF66D7D52AA9BB5F2745827CE9DD3ACF685AEF447BF3DA6A0E2A81FC231D92` |
| `BuildOut/Release64/Obj/Common_Test/Common_Test.dll` | `A537B8B256FE01A96FE290F3F6C7B6053FE62135EE8F696AFD5221B871EAF447` |

These identify the binaries from the successful run, not a promise of
byte-for-byte reproducibility across dates or toolchains. No desktop
launcher, skin, settings isolation, installer, profiling, benchmark,
signing or release was exercised by this qualification. Raw logs, TRX
files, build products and machine-specific paths were not committed
or uploaded by the qualification workflow; the disposable runner owns
its scratch cleanup. Approval and all later tasks remain separate.
