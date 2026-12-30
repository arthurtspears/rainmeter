# Working on the Rainmeter fork

Preserve existing skins while reducing measured desktop overhead. Start with
[the current work](Docs/Roadmap.md), [development](Docs/Development.md),
[branch policy](Docs/Branching.md) and [native boundaries](Docs/Architecture.md).
[ApplicationFactory](Docs/factory-baseline.md) is a design reference only.

## Before editing

From the repository root, inspect the real checkout, remotes, pending PRs and any
nearer instructions. In PowerShell or Bash run these commands one line at a time.

```text
git status --short --branch
git remote -v
git log -1 --format="%H %T %s"
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec list --json
npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec list --specs
```

Check that the resolved planning root is this checkout. Read the relevant
proposal, design, deltas, tasks and established specs. Verify the current base
and preserve other work. Never infer approval from a branch, task or document.

## Source map and constraints

- `Application/` starts the native process. `Library/` owns windows, skins,
  measures, meters, actions, scripts and the runtime side of the plugin API.
- `Common/` includes shared parsing and graphics. `PluginAPI/` and
  `Library/Exports.def` matter for compatibility. `Build/` contains build scripts,
  installers, layouts and sample skins. Respect vendored and localized content.
- Start at a skin's visible behavior. Trace callbacks as well as pixels. Add
  focused tests as responsibilities move. Keep extractions, reproduced fixes and
  measured optimizations independently reviewable. Compare before and after
  each runtime change. Never infer a speedup from fewer lines or a CI duration.
- Use isolated test profiles. Treat third-party skins, Lua, commands and plugins
  as executable input. Keep real settings, screenshots, traces, keys, binaries,
  tool caches and private project details out of Git and public CI output.
- Use ASCII and LF for new fork documentation and planning. Preserve upstream
  encodings and the special CRLF paths in `.gitattributes`. Leave local generated
  Codex workflows intact. Do not stage generated changes to `Version.h`.

## Finish and resume

Propose substantial behavior changes through OpenSpec. Keep routine work
proportional. Implement only the agreed slice. On Windows use the isolated
[build and test procedure](Docs/Development.md). From the root check the
actual diff, including staged files, and validate planning changes with
`npm exec --yes --package=@fission-ai/openspec@1.14.1 -- openspec validate --all --strict --no-interactive`.

Record evidence and limitations in the PR and relevant tasks. Update the
roadmap when the next step, a decision or a dependency changes. Resume from
Git, PR checks and the active change. Resolve discrepancies before relying on
old results. Only sync or archive completed, verified work.
