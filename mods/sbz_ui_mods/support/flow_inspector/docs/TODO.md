# Flow Inspector TODO

- Show the GUI build time in the left pane. The idea was to time `ictx.inspected_form._build` with `core.get_us_time()` and show it as a label ("Build time: N ms"). It was removed because the `debug.getinfo` calls in the widget wrappers add overhead that makes the number inaccurate. A fix would need to measure without the wrappers.
