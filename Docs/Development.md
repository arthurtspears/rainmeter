# Development and verification

Use the fork checkout root unless a command changes directory. Begin with
[branch roles](Branching.md) and [current work](Roadmap.md). Confirm the
actual remote URLs. A clone of upstream alone will lack these fork documents.

## Planning on Windows or Linux

Git and Node.js with npm are sufficient for the planning checks. This fork
uses the exact OpenSpec CLI 1.14.1. That package declares Node.js >=20.19.0.
These commands use npm's cache and require no global install or project
dependency. Run in PowerShell or Bash and check the result after each command.

```text
git status --short --branch
node --version
npm --version
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec --version
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec context --json
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec list --json
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec list --specs
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec validate --all --strict --no-interactive
git diff --check
git diff --cached --check
```

Check the effective version and local root before writing. Unavailable tools
and failed validation are different results. For a cold cache, verify the
approved registry, npm integrity checks and TLS. The expected package integrity
from `npm view @fission-ai/openspec@1.14.1 dist.integrity` at setup was
`sha512-IU9ggB7UYMDU47S0R59NH2ngJp+CK2X/r1B8+QU2Fm8LLBPFatQRO1Ia7B8nO3FHbTE7xRXAIs9NcuUF8Beeag==`.
Use the same pinned invocation to recover. Limit retrieval to two attempts of
up to two minutes each, retrying only transient failures. Stop on integrity
or trust errors. Recheck the checkout, version and root after recovery.

### Optional local Codex integration

The shared inputs are [config](../openspec/config.yaml), changes and specs.
The CLI generates six agent workflows, five with non-ASCII text. Keep the
unmodified generated bodies local so the committed bootstrap stays ASCII.
The exact seven generated paths including the target marker are listed in
[.gitignore](../.gitignore). Check for local customizations before generating.
In a fresh checkout use the following command.

```text
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec init --tools codex --profile core --no-animation
```

Verify `.agents/skills/.openspec-target` names Codex and inspect
`git status --short`. Do not force cleanup. Use the pinned CLI's `update`
for an existing installation and review changes against a disposable probe.
The core set covers explore, propose, update-change, apply-change, sync-specs
and archive-change. Read the relevant local workflow. Validate independently
with the CLI. A complete proposal and an implemented change are different states.

## Native Windows x64 qualification

Follow [upstream build prerequisites](Building.md) and [native tests](UnitTests.md).
Use Visual Studio 2026 with Desktop development with C++, v145, Windows SDK,
native C++ tests and the documented .NET Framework 4.7.1 Developer Pack.
[Build tool discovery](../Build/VisualStudioBuildTools.ps1) looks under Visual
Studio 18 Community, Enterprise or BuildTools. Confirm the discovered x64
developer environment exposes MSBuild, dumpbin and vstest.console. Record
their effective versions, OS, SDK and compiler. NSIS 3 is for packaging.
The inherited installer workflow uses 3.12. Neither signing nor packaging
is part of the first characterization.

Use a clean, separate checkout. [Build.ps1](../Build/Build.ps1) writes tracked
`Version.h` even though the path also appears in .gitignore. Use a consistent
four-part test version and CI flags across comparisons. The example version
below is a local test label. Run each command separately in PowerShell on
Windows. Stop at the first failure. Use a fresh worktree path for each build.

```powershell
git worktree add --detach ../rainmeter-baseline-x64 638f0309b20c44c1117e9646c9e60d75627cfcb4
Set-Location ../rainmeter-baseline-x64
git status --short --branch
git rev-parse HEAD
pwsh -NoProfile -File ./Build/Build.ps1 rainmeter 5.0.1.0 -IncludeTests
pwsh -NoProfile -File ./Build/Build.ps1 test
Get-FileHash -Algorithm SHA256 -Path ./BuildOut/Release64/Rainmeter.exe, ./BuildOut/Release64/Rainmeter.dll
git status --short
```

The first build selects Release x64 with tests and checks runtime dependencies.
The separate test target runs the existing Common_Test.dll and Rainmeter.dll
test containers. Confirm both contributed tests and capture counts, failures
and skips. A stale output directory or a build without `-IncludeTests` is
insufficient. Return to the original checkout for planning. Inspect generated
changes before retiring only the worktree you own. Keep build products local.

## Inherited automation

At the initial revision, [build.yml](../.github/workflows/build.yml) selects
Windows builds for eligible pushes and PRs when enabled. A branch push and
its PR can both consume compute, including documentation changes. The PR
path runs tests and packaging without the push-only object cache and three
uploads (release files, symbols, installer). Cache keys include the commit.
PluginAPI and RainLexer have additional path filters. RainLexer transfers
builds between jobs. SignPath and WinGet flows use tags or manual dispatch.
No matrix or explicit retention period was found. Actual storage quantities,
fork enablement and required checks must be verified on GitHub.

Preserve validation. Use runner-local outputs for new routine checks and name
the consumer and expiry for any retained deliverable. Keep cache churn,
transient disk, retained artifacts and run time separate. No runner, workflow,
secret, signing or release settings change as part of this setup.

## Evidence boundary

Setup on 2026-12-29 used a Linux worktree based on `638f030`, Git 2.56.1,
Node.js 24.24.0 and npm 11.21.3. OpenSpec 1.14.1 resolved the local root
and validated the initial proposal. No established specification was created.
The Windows instructions above are source-derived and unexecuted at setup.
Consult the fork PR and its actual checks for subsequent evidence.
