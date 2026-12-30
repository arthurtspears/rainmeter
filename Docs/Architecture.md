# Native architecture and decisions

Observed at [638f030](https://github.com/rainmeter/rainmeter/commit/638f0309b20c44c1117e9646c9e60d75627cfcb4)
on 2026-12-29. These are source observations and test targets. No timing
measurements or runtime qualification are implied.

## Trace a bar that appears to stand still

1. [Application.cpp](../Application/Application.cpp) loads Rainmeter.dll and
   calls ordinal 1. [Rainmeter.cpp](../Library/Rainmeter.cpp) owns process-level
   state, instance coordination and the Windows message loop.
2. [Skin.cpp](../Library/Skin.cpp) reads the skin, creates measures and meters,
   manages a window and schedules updates. A meter timer enters `Skin::Update`.
   Occlusion policy can skip work and later advance section counters.
3. [Section.cpp](../Library/Section.cpp) maintains divider and counter state.
   [Measure.cpp](../Library/Measure.cpp) also handles pause, disable and dynamic
   options. In the normal skin loop a successful measure update invokes the
   update action path before the change action check. The latter has its own
   conditions. Refresh, a forced skin update and an explicit section update
   follow distinct paths. Test each before sharing logic.
4. [MeterBar.cpp](../Library/MeterBar.cpp) can report success on a due tick
   with a bound measure even when the relative value repeats. The skin calls
   the meter's update action on success. It updates relative layout, considers
   a redraw, performs post-update work and then runs the skin update action
   when configured. Drawing goes through [Canvas](../Common/Gfx/Canvas_Win.cpp).
5. [MeasurePlugin.cpp](../Library/MeasurePlugin.cpp) can invoke plugin callbacks
   inline. Call duration is a possible contributor to a slow tick. Profile it
   before proposing concurrency or changing callback order.

One unchanged number can still have an observable effect. For example, a bar
can increment a separate counter through its update action. Returning false
on value equality could suppress that action. Conversely, executing an action
does not prove a frame was presented. Compare event traces and rendered output
independently. A scrolling graph may need a new sample even at constant input.

## Decisions for the fork

| Decision | Reason | Evidence needed to reconsider |
| --- | --- | --- |
| Keep native Rainmeter and its skin format as the starting point | Existing INI includes, Lua bindings, actions and DLLs depend on the engine | Demonstrated compatibility on real and deterministic skins, with profiled costs |
| Characterize from outside before extracting a responsibility | Existing native tests cover components, while timing and action order span classes | A repeatable behavioral difference should lead to a smaller reproducer |
| Add instrumentation at the boundary under study | Timing hooks can affect the cost being measured | Compare with an uninstrumented control before using a probe for performance claims |
| Defer hosting decisions | A DLL entry point alone says little about message pumps, shutdown or process identity | See [Factory fit and gaps](factory-baseline.md) |

Keep the initial dependency direction simple. An external test driver observes
a disposable native process. No application dependency on the driver, a managed
host, an IDE, or a model is required. Use [the roadmap](Roadmap.md) for possible
later separations. The order is open to evidence.
