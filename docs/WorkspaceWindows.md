# Detached workspace windows

The application presents three independent windows:

- **Planetary System Simulator** — the 2D system view and simulation controls.
- **System diagnostics and orbital elements** — energy and momentum diagnostics plus osculating orbital data.
- **Simulation event journal** — event list, filters, and selected-event details.

All windows are owned by the main form and use the same simulation engine. Closing either auxiliary window hides it rather than destroying it or stopping the simulation. The corresponding toolbar button brings it back.

Window placement is stored in a JSON file beside the executable. Each window has its own object (`Main`, `Diagnostics`, or `Events`) containing its position, size, and normal/maximized state. On startup, saved bounds are restored when they still intersect a monitor work area. If a saved monitor is no longer available, the window is moved to the primary monitor so it remains accessible.

The main form restores its placement from its first-show event, after VCL has applied the form's configured startup position. All three placements are saved when the application is closed.
