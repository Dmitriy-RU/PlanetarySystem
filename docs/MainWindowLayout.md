# Main window layout

The main application window is organized into three horizontal regions:

- A single-row toolbar at the top contains simulation, checkpoint, settings, diagnostics, event-journal, view-reset, and simulation-speed controls.
- The central client area contains the object tree on the left and the 2D system workspace on the right. A splitter lets the user resize the object-tree area.
- A status bar at the bottom displays the simulation state, elapsed simulation time, and completed integration steps.

The object tree is initially populated from the current system state. At this stage it is a flat list under the system root; logical groups and object relationships belong to the scenario-editor work. Selecting a body in the tree highlights it in the workspace. Clicking a body in the workspace selects the corresponding tree item. Selection moves the camera only when the body is outside the workspace or within 20 pixels of an edge.

The diagnostics and event-journal windows remain independent auxiliary windows. Their existing show/hide behavior and placement persistence are unchanged.

Context menus, catalog access, and persistence of the splitter position remain separate follow-up changes.
