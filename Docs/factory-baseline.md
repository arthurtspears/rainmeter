# ApplicationFactory fit for Rainmeter

Decision on 2026-12-29 for `arthurtspears/rainmeter` at upstream `638f030`:
use ApplicationFactory as a design reference only. This is an existing native
Windows application. The fork inherits Rainmeter's source tree and build.
No Factory packages, templates, source files, submodules or runtime dependencies
are adopted. The private reference revision and review evidence stay outside
this public repository. A fresh checkout can perform all fork work without it.

| Concern | Current fit | Evidence required before adoption |
| --- | --- | --- |
| Startup and shutdown | A single lifecycle owner is a useful design principle | Demonstrate failure propagation, cancellation, shutdown and recovery in an interactive Windows session |
| Managed supervision | Candidate for a separate evaluation only | Prove session identity, supported consumption model, dependency compatibility, control permissions and observable readiness |
| Native embedding | Unqualified | Establish ownership of the message loop, global state, callbacks, DLL lifetime and teardown before attempting in-process use |
| Designer, diagnostics and AI tools | Future consumers | Identify a concrete need and test an isolated preview without changing the installed application |

Rainmeter retains ownership of skins, rendering, native commands, Lua and plugin
semantics. Keep any future managed composition independent of skin-selected
code. A successful process start alone does not demonstrate a usable skin.

If hosting is revisited, inspect and pin the then-supported Factory release or
revision in an authorized record. Compare it with the previous review, verify
its consumer example and packaging terms, and qualify a separate process first
against the [native baseline](Architecture.md). Measure startup and steady-state
cost, test both normal and failed teardown, and verify standalone fallback.
Record any actual dependency, ownership and update route before adoption.
No cross-repository build is needed for the [current work](Roadmap.md).
