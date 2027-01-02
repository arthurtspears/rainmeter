# Tasks

## 1. Qualify the original runtime

- [x] 1.1 Build unmodified upstream revision `638f0309b20c44c1117e9646c9e60d75627cfcb4` in an isolated Windows x64 checkout. Verify the runtime dependency check and both native test binaries. Record actual versions, commands, test counts, source identity, executable and DLL hashes, and any generated changes in a sanitized build record.
- [x] 1.2 Document the disposable desktop setup and verify the candidate launch procedure with no loaded skins. Confirm instance and settings isolation, ordinary exit and no writes to an existing user profile.

## 2. Characterize a scheduled update

- [x] 2.1 Add a minimal authored skin and deterministic input sequence with two dividers, a bar and an action counter. Run the original engine, review the ordered events and visual checkpoints for startup, stable and changing inputs, refresh and unload, and document the reference fixture.
- [x] 2.2 Automate replay and compare to the reviewed trace. Verify a repeated reference run passes and a deleted or reordered event, wrong visible counter and unexpected post-unload event each produce a localized mismatch.
- [ ] 2.3 Exercise ambiguous instance routing, timeout and incomplete cleanup. Verify that the driver refuses unsafe commands, reports the phase and any leftovers, preserves unrelated files and sessions, and excludes incomplete runs. Document recovery.

## 3. Establish the cost comparison

- [ ] 3.1 Add timed idle and active samples outside trace capture. Verify user plus kernel CPU units against known deltas. Record private bytes and total working set for the owned process. Test byte units, timestamps, coverage, missing reads and summaries. Check probe cost, reject stalled workloads and zero-duration samples, and document the protocol and command.
- [ ] 3.2 Test comparison decisions with fixed report pairs. Cover missing identity, different settings, insufficient samples, lost callbacks, noise, inconsistent direction and resolvable changes in both directions. Test missing memory samples and lower CPU with higher memory. Document precedence, signed results and trade-offs per metric and condition.
- [ ] 3.3 Run two independent series on the same build. Verify matching behavior and counts, record each metric's variation and noise floor by condition, freeze the protocol, and confirm the control claims no improvement. Make the sanitized evidence and reproduction steps available for the first extraction.

## Task records

- 1.2 [Specialist work order](work-orders/1.2/work-order.yaml) and [handback](work-orders/1.2/handback.yaml).
- 2.1 [Specialist work order](work-orders/2.1/work-order.yaml) and [handback](work-orders/2.1/handback.yaml).
- 2.2 [Specialist work order](work-orders/2.2/work-order.yaml) and [handback](work-orders/2.2/handback.yaml).
- 2.2 [Administrator review and repair 01](work-orders/2.2/repair-01.yaml).
- 2.3 [Specialist work order](work-orders/2.3/work-order.yaml) and [handback](work-orders/2.3/handback.yaml).
