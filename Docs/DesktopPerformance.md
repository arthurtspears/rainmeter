# Desktop performance experiments

The [roadmap](Roadmap.md) separates the small S3 control from these later
experiments. The first decision is where the original engine spends time
and memory on a real desktop. No experiment below selects a new renderer,
public API, scheduling policy or package dependency.

## S4 - Representative workloads

Start small. Add a case when it tests a distinct risk. Reuse controls
instead of multiplying every workload by every display and option.

| Workload | First comparison | What must remain correct |
| --- | --- | --- |
| Idle and static | No skins, then a static composition and a clock | No unsolicited activity, correct time and interaction |
| Bundled | Run [illustro System](../Build/Skins/illustro/System/System.ini) unchanged, then the suite | Native configuration, visible values and actions |
| Monitoring | Authored per-core graphs, RAM, swap and network at 250 ms and 1000 ms, then concurrent mixed dividers | Per-measure intervals, history, freshness and callbacks |
| Visual | Transparent images, text, graphs and animation, varying changed area at fixed window size | Alpha, layout, scrolling, input and settled frames |
| Dynamic | Dynamic options, nested actions and a reviewed local Lua fixture | Execution order, forced updates, pause, refresh and unload |
| Full desktop | Combine launchers, panels, clocks and monitors, then cover part or all of the desktop | Hit testing, click-through, z-order and visible secondary displays |
| Scaling | Increase active skins, measures and meters one dimension at a time | Work completed, sustained memory and response under load |

The monitoring intervals are test inputs. Preserve existing skin settings.
Run authored local inputs before considering a trusted external sensor
package. Pin package revision, enabled features, provider, sensor mapping
and update rates. Keep third-party assets and personal configuration outside
the repository. No single gadget or hardware vendor defines the baseline.

### Physical display and gaming trials

- Record OS, GPU, driver, display topology, actual modes, scale, variable
  refresh settings, visibility, power policy and skin coverage. Distinguish
  requested acceleration from observed device and fallback. Compare software
  and accelerated drawing as separate conditions with matched inputs.
- Start on one display. Test 60 Hz and 170 Hz where available, then mixed
  refresh and DPI, then up to four 3840 x 2160 displays where feasible.
  Record actual refresh per output. A hosted desktop qualifies behavior
  within its observed configuration. Reserve physical display claims for
  measured hardware. No equipment purchase or private runner is implied.
- Compare the same repeatable foreground workload alone, with idle Rainmeter,
  and with the active desktop. Include fullscreen and borderless cases with
  a visible secondary screen. Alternate order and control background load.
  Track foreground frame-time median and p95/p99, delayed frames, visible
  animation intervals and input-to-visible latency where measurable. Record
  the measurement boundary. Draw calls alone cannot establish visible pacing.
- Reuse the [S3 protocol](../openspec/changes/establish-native-performance-baseline/design.md)
  for process CPU and memory. Calibrate repeatability by condition, record
  actual sample counts and flag insufficient precision. Include time after
  refresh and unload to investigate retained resources. Report process,
  compositor and foreground costs separately where attributable.

Deliver a pinned workload manifest, sanitized results, reproduction steps,
unavailable cases and the first repeatable bottleneck or a reason to defer.
Confirm equivalent work and preserve visual and action checks outside timing.
Do not extrapolate from a single bar, a single monitor or an average FPS.

## S5 - Architecture questions to test

### Can several measures safely reuse one observation?

[HardwareUtil](../Common/HardwareUtil_Win.cpp) obtains an array for a
logical processor query. [MeasureCPU](../Library/MeasureCPU.cpp) keeps its
own previous times. Aggregate CPU has a separate path. Physical and swap
measures can also request the same memory snapshot independently.
[NetworkUtil](../Common/NetworkUtil.cpp) already limits interface table
refreshes to a 250 ms interval. That precedent does not establish the right
freshness policy for other sources.

Measure acquisition calls, allocations, CPU cost and sample age first.
If repeated work matters, start with one synchronous typed source and one
eligible update interval. Keep discovery outside the hot path. The arrows
below show dependencies. Providers publish and measures pull through narrow
interfaces. Storage owns snapshot lifetime.

```mermaid
flowchart LR
    Provider -->|publish| Writer
    Store -.->|implements| Writer
    Store -.->|implements| Reader
    MeasureA -->|read| Reader
    MeasureB -->|read| Reader
```

- Prefer complete, timestamped observations with a version and explicit
  validity. Compare a direct read against the proposed shared path, including
  contention, retained memory and stale or failed reads. Introduce threads
  or cross-process memory only for a measured need.
- Preserve each consumer's previous values, divider, averaging, conditions
  and graph history. Test staggered consumers, option changes, stale data,
  forced updates and counter resets. Share only compatible observations.
  Preserve legacy plugin and Lua side effects.
- Compare demand-driven polling with notification-based invalidation where
  a source supports it. Avoid waking consumers with no demand. Coalesce
  redundant visual work only when safe. Discrete events and ordered actions
  must survive. A notification alone cannot advance a skin's logical clock.

### Can smooth animation cost less CPU?

Separate observation cadence, skin evaluation and presentation. At 250 ms
there are four real samples per second, even on a 170 Hz display. Preserve
the samples and action schedule. Experiment with moving a retained graph
between samples. Measure smoothness and any added latency. Interpolation
must never create history, drive actions or silently change legacy visuals.

[Skin](../Library/Skin.cpp) uses update and transition timers and calls
UpdateLayeredWindow via a device context from the [canvas](../Common/Gfx/Canvas_Win.cpp).
Measure drawing, synchronization and presentation separately. Compare
unchanged and changing content. Prior work on deferred redraw (c74c1a5)
and the [scheduled fixture](ScheduledUpdateBaseline.md) show why bounds,
unchanged fill and action logs alone cannot establish visible output.

If supported by profiling, prototype retained content and display-aware
composition for a small animated region. Compare DirectComposition or
another native path against the existing accelerated path. Check transparent
pixel input, covered windows, device loss, refresh, DPI changes and mixed
refresh displays. Let static scenes go quiet. Avoid a global fixed frame
rate or polling sensors at display frequency. Evaluate an animated vector
asset similar to SVG later for fidelity, authoring, resource use and safe
loading before choosing a format.

## Longer-term reuse

Explore a shared native parser, evaluation and preview path for a skin
composer. Revisit versioned packages and [ApplicationFactory](factory-baseline.md)
only after proving a second consumer. Keep an optional provider API separate
from existing skin syntax. Explore package upgrades that preserve user
overrides and sensor mappings. Each requires its own compatibility evidence.
