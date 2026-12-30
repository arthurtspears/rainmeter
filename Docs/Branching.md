# Fork branches and contributions

Use the fork [arthurtspears/rainmeter](https://github.com/arthurtspears/rainmeter)
for development. [rainmeter/rainmeter](https://github.com/rainmeter/rainmeter)
is upstream. Check URLs, not just remote names. This guidance takes effect
through the fork's review process. It grants no write or release authority.

## Within the fork

- The fork's `master` is the integration and planning branch. Start work in
  an isolated checkout on `work/<task>/<agent>`. Check open PRs and coordinate
  edits to common paths such as Skin.cpp. Record scope and ownership in the PR.
- For a single change, use a PR directly into the fork's `master`. If several
  slices need a shared feature branch, squash each completed worker slice there
  and use a normal merge commit for the feature PR. A cohesive repair may use
  squash. No additional staging or deployment branch is assumed.
- Reconcile advancing targets on the owned branch. Preserve both sides and
  record any conflict resolutions. Check the combined diff and refresh affected
  tests and review. Respect freezes, repository checks and protections. Avoid
  rewriting shared history. Verify the actual merged result before depending on it.
- Apply [development checks](Development.md) to the relevant scope. Link the
  tested revisions, failures and unrun checks. A reviewer should be able to
  reproduce a regression or measurement without private infrastructure.
- If delivery changes active parent or peer planning, reconcile those changes
  in the same reviewed promotion when allowed, or follow up using promoted
  evidence. Dependent work waits for verified authoritative planning. Use
  ordinary OpenSpec sync and archive for completed standalone changes.
- No branch confers permission to dispatch private runners, sign, release,
  publish, merge, delete branches or contact upstream. Follow the task's scope.

## Keep contributions independent

Start upstream candidates from a freshly verified upstream revision. Bring
over only the relevant tested change and its reproducer. Inspect the entire
upstream diff for fork-only guidance, planning, workflow and unrelated changes.
Repeat applicable checks against that base. Preserve notices and attribution.

For a bug found during extraction, record the failing behavior on the original
revision. Isolate the correction and regression test from the mechanical move.
If behavior is ambiguous, preserve it and document the question. Include
measured trade-offs where relevant. Check current contributor rules and disclose
AI assistance transparently before any separately authorized submission.
