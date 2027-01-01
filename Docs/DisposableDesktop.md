# Disposable Windows desktop qualification

Task 1.2 of [establish-native-performance-baseline](../openspec/changes/establish-native-performance-baseline/tasks.md)
was qualified on 2027-01-01. This establishes a bounded portable, zero-loaded-skin
launch and shutdown baseline. It does not establish skin behavior, performance,
installation safety on a real workstation, or general fault recovery.

## Exact evidence

| Identity | Commit | Tree |
| --- | --- | --- |
| Promoted base | `69ac5e7346b0df1e3eae805a0bcb1a62db60ab02` | `c3694e21ed265713b569bad58a52e700ca494c54` |
| Native reference | `638f0309b20c44c1117e9646c9e60d75627cfcb4` | `63dfd7ea0af39a13e6444c96f50c832eabe5e1bb` |
| Desktop preflight controller | `5886eabdfaece87033b91c7c13f1130acc950161` | `af56df5b272336b2801a1dd49412c768120e30c8` |
| Full qualification controller | `a568bad3bf5325e396b366acb8f0d838b19d6fa4` | `2a82f2c085b01c18f7e811a8f7cf550a434bd30a` |

- [Initial desktop preflight, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53193407950/job/164723766126):
  PASS, no native launch. This resolved whether the authorized hosted runner
  actually has an interactive desktop.
- [Full qualification, attempt 1](https://github.com/arthurtspears/rainmeter/actions/runs/53194092478)
  and [desktop job](https://github.com/arthurtspears/rainmeter/actions/runs/53194092478/job/164725951777):
  PASS, both source checkouts verified, exact native build, tests, desktop
  preflight, staged launch, steady observation and exit passed in one job.
- Exact [workflow](https://github.com/arthurtspears/rainmeter/blob/a568bad3bf5325e396b366acb8f0d838b19d6fa4/.github/workflows/native-baseline-1-2.yml),
  [desktop probe](https://github.com/arthurtspears/rainmeter/blob/a568bad3bf5325e396b366acb8f0d838b19d6fa4/openspec/changes/establish-native-performance-baseline/work-orders/1.2/desktop-probe.ps1),
  and [portable observer](https://github.com/arthurtspears/rainmeter/blob/a568bad3bf5325e396b366acb8f0d838b19d6fa4/openspec/changes/establish-native-performance-baseline/work-orders/1.2/portable-launch.ps1)
  are retained in Git history and removed from the review candidate.
- The separate inherited [controller push build](https://github.com/arthurtspears/rainmeter/actions/runs/53194092552)
  passed. It uses the event checkout, normal cache/packaging effects and
  date-based version metadata. It is not the reference runtime evidence.

## Desktop and native build

The runner was the standard GitHub-hosted `windows-2025-vs2026`, image
`win25-vs2026` version `20261213.340.1`, Microsoft Windows Server 2025
Datacenter 10.0.26100 x64, PowerShell Core 7.6.11. GitHub describes a fresh
virtual machine for each standard hosted job
([runner documentation](https://docs.github.com/en/actions/concepts/runners/github-hosted-runners)).
No personal or pre-existing user session was attached. No accounts, policy,
service, elevation, private fleet or installation changes were requested.

Actual WTS state was Active (0), protocol console (0), nonzero session,
interactive visible WinSta0, thread Default and input desktop matched. A
private hidden STATIC window was created, found in both input-desktop and
top-level enumeration with the observer's PID, and destroyed. A shell
window was present. WMI confirmed a loaded non-special current profile;
the actual roaming, local and Documents known folders were contained in
that profile and neither they nor their ancestors were redirected through
reparse points. Rainmeter paths, association keys, processes and window
classes were absent. The gate was checked before build, before staging,
and again immediately before arming monitors and launch.

The workflow reused the [Task 1.1 native procedure](NativeBaseline.md) in a
separate pristine checkout with no BuildOut, no cache and no uploaded artifacts.
The x64 Visual Studio 2026 Enterprise 18.0 developer environment (18.13.0,
MSVC 14.52.37025, v145), SDK 10.0.26100.0, .NET Framework 4.7.1
targeting assemblies, cl 19.52.37032.0, MSBuild 18.13.1.56102,
dumpbin 14.52.37032.0 and VSTest 18.0.12403.143 were verified. The native
build ran in a child with the reference SHA override and produced Release
x64 5.0.1.0, unofficial metadata, build date 2027-01-01, and tests enabled.
The only tracked change was the expected generated Version.h. All five
recursive Release64 DLL/EXE dependency scans exited zero with no disallowed
MSVCP/VCRUNTIME DLLs. The combined run passed 200/200; independent TRX
counters and unique results confirmed 144/144 Common and 56/56 Library,
zero skipped or failed.

| File | SHA-256 (fresh reference build or staged input) |
| --- | --- |
| Rainmeter.exe | `A2E25504DDE3B994E2147D98E5800F0383DA73A7BACF0315A00CCBE4652DA8BE` |
| Rainmeter.dll | `72715D361341932F8C7409F60879D6837A100593B00A97B59C5970FE076CDEA2` |
| Common_Test.dll | `F6C3DA9E0F58A252C26B1CDA07FCFBF6912BBEB87E0B3F64CBE2EC26E4421205` |
| Languages/1033.rmlang | `D3FA5D18BFA1D90E0663AA357EBBC498D2363B371916129CDEB2B42FFCC15A34` |
| Skins/illustro/Clock/Clock.ini | `45B2D5644208A29E7E90CC74E130C0FB77C35099E9DBD17FFC010080A3EF1D8D` |

The EXE and DLL hashes matched before copying, after staging, and from the
actual process image and loaded module paths. These are not Task 1.1 binaries
or hashes from inherited CI.

## Reproduce the bounded launch

Use only a fresh, isolated, interactive Windows x64 desktop with no existing
Rainmeter installation or user session, and the exact verifier revision above.
The workflow is limited to the assigned fork branch, immutable checkout
action, read-only contents, nonpersisted credentials, finite 45-minute job
timeout and no extra credentials, cache, uploads or self-hosted fallback.
Run the desktop gate first, then the native build and test step, and then the
observer in the same job. The observer rechecks the gate as described above.
Do not run the isolated observer on a normal desktop.

In the verified workflow, the child executable and library were copied to a
unique empty absolute local directory under the runner temporary root,
outside every registered user profile; stage paths and ancestors were
checked for redirects. No installer or downloaded plugin was used.
The only skin was the reviewed pinned stock `Build/Skins/illustro/Clock/Clock.ini`,
copied without its assets to `<root>/Skins/illustro/Clock/Clock.ini`. It was
present for discovery, not activation. The existing private Skins directory
prevents default-skin copying, and the discoverable INI avoids a no-skins
dialog. No default layout was copied. From the native checkout, generate
the English resource with the pinned script:

```powershell
pwsh -NoProfile -NonInteractive -File ./Build/GenerateLanguages.ps1 -Locale en -RuntimeOnly -OutputDirectory $stage/Languages
```

The observer checks the command exit and resource presence, hash and actual
language selection. Pre-create `Rainmeter.ini` and `Rainmeter.data` with
UTF-16 LE BOM. Replace the placeholder below with an actual literal,
absolute existing private skin path, not an environment expression:

```ini
[Rainmeter]
SkinPath=<root>\Skins
Language=1033
Logging=1
DisableAutoUpdate=1
[illustro\Clock]
Active=0
```

`Rainmeter.data` contains only `[Rainmeter]`. There are no startup actions,
active layouts, desktop work area options or pending update files. Launch the
full staged executable **without arguments**, with the stage as working
directory, only after both protection monitoring and identity gates are armed:

```powershell
$process = Start-Process -FilePath $exe -WorkingDirectory $stage -PassThru
```

The exact linked observer is required rather than using this example on its
own. It retains the returned process handle and timestamps/identity, uses
a 30-second initialization deadline, 2-second bounded message calls,
at least five seconds of observation, 15-second quit deadline and 1.5-second
notification drain after normal exit.

## Runtime results

| Acceptance | Result and observed evidence |
| --- | --- |
| Instance isolation | PASS. No initial Rainmeter process/windows. Unique matching owned process with retained handle, creation time, PID, same interactive session, staged image and loaded DLL; one hidden control and one hidden tray window. Ownership rechecked immediately before each directed message. |
| Settings isolation | PASS. Actual startup log Path, SkinPath, SettingsPath and IniFile matched canonical private paths; build commit prefix 638f0309 and English (1033) confirmed. No modal errors or warnings; private inventory checked before and after. |
| Zero loaded skins | PASS. Active=0 for the sole config before and after, no logged activation/refresh/deactivation, no RainmeterMeterWindow (including hidden) or owned visible/modal windows observed throughout initialization and 5,049 ms steady observation (40 samples); responsive WM_NULL to both windows, successful tray WM_COPYDATA 5101 query returned null for illustro\\Clock. A transport failure is not a null result. |
| Ordinary exit | PASS. Reverified the owned DummyRainWClass window with title Rainmeter control window, then sent only WM_COPYDATA with dwData=1 and NUL-terminated Unicode !Quit. Delivery and exit verified separately. Exit code 0, no forced cleanup, no remaining process or owned/relevant windows. |
| Profile protection | PASS for the specified protected scope. Four absent Rainmeter paths watched; zero matching file events and zero monitor errors. Both registry parent notifications remained unsignaled. All protected paths and keys were still absent after exit and drain. No existing user's profile was attached or reused. |

The safe synthetic rejection controls ran before launch: wrong owner,
undelivered message with null result, successful but non-null skin query,
meter-window class, nonzero exit and forced exit. A real task-owned scratch
sentinel was created and deleted and its transient event was detected despite
its absent final snapshot. The four original build verifier negative controls
also passed. The broader Task 2.3 fault-injection exercise was not started.

## Observed writes and boundary

The pre/post private stage inventory identified only these changes:

- `Rainmeter.ini` changed hash, with Active=0 retained. The source-confirmed
  logging path calls `Logger::SetLogToFile`, which writes the Logging option;
  `IniFile::ApplyWriteKey` rewrites the selected line with CRLF even if the
  value is the same. This explains why byte identity is not a requirement.
  The run retained the hash comparison and inactive-flag check, not a
  per-key or byte-level diff, so the exact changed bytes are not asserted.
- `Rainmeter.log` was generated by logging; actual path and language
  entries were checked without disclosing machine paths.
- `Skins/@Vault` and `Skins/@Vault/Plugins` were generated by
  `Rainmeter::CreateComponentFolders`. They are empty directories, not
  installed or loaded plugins.
- No other file or directory was added, removed or content-modified.
  No stats file was generated. File hashes, not all metadata, were audited;
  the source can set a pinned attribute on the private Skins directory.

Protection was scoped to actual roaming Rainmeter, Documents/Rainmeter,
local application Rainmeter and profile AppData/LocalLow/Rainmeter, plus
HKCU Software/Rainmeter, Software/Classes/.rmskin and
Software/Classes/Rainmeter.SkinInstaller. The four paths were absent, so
watchers on their nearest existing parent observed name, attribute, write
and size changes to the first absent component, including rename endpoints.
Any protected event or watcher error fails qualification. Registry
notifications on the two existing parents monitored direct subkey-name
changes; an absent protected key must be created before it can contain
values, and any signal (including unrelated parent name changes) fails
the check. Before/after absence and the armed observers covered launch
through the bounded post-exit drain. The only real write control was in
task-owned scratch, not the profile.

This is protection evidence for that specific Rainmeter state on a fresh
VM, not a system-wide, process-attributed filesystem or registry audit.
It does not assert that Windows itself never writes generic user caches
or system state, capture all metadata, guarantee unobserved sub-sample
window lifetimes independently of the native log, or prove protection
on an existing production profile. No personal files were inspected.
Observed process ownership, a reviewed inactive configuration, sampled
windows, log checks and a successful null runtime query are complementary.

## Architecture and cleanup

The pinned [launcher](../Application/Application.cpp) loads Rainmeter.dll
and invokes ordinal 1. [Rainmeter.cpp](../Library/Rainmeter.cpp) selects the
adjacent INI only when it exists and no argument redirects it. Missing
INI selects AppData; a separate settings directory can invoke
EnsureSkinInstallerAssociation. Invalid skins can fall back to Documents
in default-location mode. This is why the external observer establishes
the private root before invoking the launcher. A per-INI mutex is not
a global command-routing boundary. Never use a second global
`Rainmeter.exe !Quit` invocation for this experiment.

The exact source path is MainWndProc -> DelayedExecuteCommand ->
[DoQuitBang](../Library/CommandHandler.cpp) ->
[tray IDM_QUIT](../Library/TrayIcon.cpp) -> PostQuitMessage(0).
[RainmeterQuery.h](../Library/RainmeterQuery.h) identifies the tray query;
its return value is distinct from message delivery. These source lessons
support the external-observer direction in [Architecture.md](Architecture.md)
without adding dependencies to production.

There were no failed positive attempts. No forced cleanup was needed.
The temporary workflow and observer scripts were removed from the candidate;
Git history preserves reproduction. Raw observations, generated headers,
binaries and staging files remained local to the disposable VM, with no
temporary artifact upload; the hosted job terminated successfully and its
machine is disposable. This is Specialist self-review, not independent
Administrator review or graduation. Task 1.2 is the only proposed task
status change; the baseline OpenSpec change remains active.
