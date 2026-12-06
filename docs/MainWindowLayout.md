# Main window layout

The main application window is organized into three horizontal regions:

- A single-row toolbar at the top contains simulation, checkpoint, settings, diagnostics, event-journal, view-reset, and simulation-speed controls.
- The central client area contains the object tree on the left and the 2D system workspace on the right. A splitter lets the user resize the object-tree area.
- A status bar at the bottom displays the simulation state, elapsed simulation time, and completed integration steps.

The object tree is initially populated from the current system state. At this stage it is a flat list under the system root; logical groups and object relationships belong to the scenario-editor work.

The diagnostics and event-journal windows remain independent auxiliary windows. Their existing show/hide behavior and placement persistence are unchanged.

The workspace layout does not yet add object selection, context menus, catalog access, or persistence of the splitter position; those are separate follow-up changes.
