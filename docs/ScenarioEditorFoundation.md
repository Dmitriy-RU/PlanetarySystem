# Scenario editor foundation

The main form now owns a logical `TScenario` document independently of the simulation engine.

## Startup

- A new application session starts with an empty scenario.
- The physical initial state is created through `TScenarioInitialStateBuilder.Build`.
- An empty scenario produces an empty `TSystemState`; the simulation Start command remains disabled until a central star exists.
- The former hard-coded five-body demonstration system has been removed from main-form startup.

## Object tree

The object tree is populated from the logical scenario rather than from the physical state:

- The system root contains the central star and scenario groups.
- Bodies are placed under their assigned group.
- Natural satellites are nested under their parent planets.
- Body-node data retains the scenario body's physical-state index, allowing existing workspace selection and visibility logic to continue working.
- Workspace-to-tree selection now traverses the full hierarchy.

The simulation engine continues to receive only `TSystemState`. It does not receive or depend on `TScenario`.

## Scenario document commands

The **File** menu provides **New scenario**, **Open scenario...**, and **Save scenario**. Scenario files use the existing independent scenario persistence format and the `.pscenario.json` extension.

- A new application session starts with an untitled, empty scenario.
- The window caption shows the current scenario filename; an asterisk marks unsaved logical scenario changes.
- Creating the central star, creating a planet or natural satellite, and editing body properties mark the scenario as modified.
- New/Open and checkpoint loading ask whether to save, discard, or cancel when the current scenario has unsaved changes.
- Opening a scenario validates the file before replacing the current document. The simulation engine is rebuilt from the loaded logical scenario, so the new document starts at its generated initial state rather than restoring a previous run.
- Scenario replacement is blocked while the simulation is running or paused.
- Save writes to the current scenario file; the first save opens a Save dialog.

The toolbar **Save state** and **Load state** buttons remain simulation checkpoint operations. They use the `.psim.json` format and preserve the physical simulation state, time, events, trajectories and run settings. Loading a checkpoint also restores its embedded logical scenario.

Scenario files currently persist the logical scenario model only. Camera position/zoom, visualization reference body, and per-body visibility are not yet included in the scenario file and remain a separate editor-document enhancement.


## Creating the central star

- On an empty workspace, the context menu offers **Create central star...** while the scenario is empty and the simulation engine is idle.
- The dialog requests the star name, mass in solar masses, and physical radius in AU. Numeric values use a dot as the decimal separator.
- The star is created at the scenario's logical origin; the initial-state builder then produces the physical state and barycentric frame.
- Creating the star rebuilds the idle simulation engine from the scenario while preserving its current integration and visualization settings. Checkpoint-loaded systems cannot be modified through this command.


## Creating planets

- On a free workspace area, choose **Create planet...** from the context menu. This command is available only when a central star exists, the simulation is idle, and the physical state still corresponds to the logical scenario.
- The editor enters placement mode. Left-click a free point in the workspace to define the initial radial vector relative to the central star in the XY workspace plane; right-click cancels placement.
- The click determines the initial distance from the star and direction in the workspace plane. The planet dialog requests name, mass in solar masses, physical radius in AU, initial distance in AU, eccentricity, inclination, and argument of periapsis. The initial distance is prefilled and editable; true anomaly is derived from the clicked direction and argument of periapsis.
- Semi-major axis is derived from the initial distance, eccentricity, and true anomaly using the conic radius equation, so changing eccentricity does not silently move the planet to a different initial distance. Inclination and argument of periapsis orient the resulting orbital plane; the placement tool remains an approximate 2D aid.
- This first UI increment supports elliptic Keplerian orbits. Other orbital-size modes and initial-velocity input remain supported by the scenario model and will receive dedicated editor controls later.
- A candidate scenario is validated and converted to a physical state before it replaces the current scenario. On success, the idle engine and object tree are rebuilt.

## Creating natural satellites

- Select a planet in the object tree and choose **Create natural satellite...** from its context menu. The command is available only for planets while the simulation is idle.
- The editor enters placement mode. Left-click a point in the workspace to define the satellite's initial radial vector relative to the selected planet in the XY workspace plane; right-click cancels placement.
- The dialog requests name, mass in solar masses, physical radius in AU, initial distance from the planet in AU, eccentricity, inclination, and argument of periapsis. The click supplies the initial distance and direction; true anomaly is derived from the clicked direction and argument of periapsis.
- Semi-major axis is derived from the initial distance, eccentricity, and true anomaly, preserving the clicked initial radius. The scenario model assigns the satellite to its parent planet's group and the object tree nests it under that planet.
- A candidate scenario is validated and converted to a physical state before it replaces the current scenario. On success, the idle engine and object tree are rebuilt.


- Before creating a natural satellite, the editor estimates the parent planet's Hill radius from its osculating periapsis around the central star and the planet/star mass ratio.
- If the satellite apoapsis exceeds half this estimated Hill radius, the editor displays a warning and lets the user cancel or continue. This is a conservative rule-of-thumb warning, not a proof of long-term orbital stability; the initial two-body Keplerian velocity calculation is unchanged.

## Editing physical body properties

- From the object tree or a body on the workspace, choose **Properties...** while the engine is idle.
- For the central star, **Properties...** edits its name, mass (solar masses), and physical radius (AU).
- For a planet, asteroid, or natural satellite, the same dialog edits its name and complete orbit definition.
- Keplerian mode supports semi-major axis, period, periapsis, apoapsis, or both apsidal distances as the size input. Eccentricity, inclination, argument of periapsis, and true anomaly are editable. Semi-major axis may be negative for hyperbolic trajectories; parabolic trajectories are entered by periapsis and eccentricity 1. Period and apoapsis inputs are restricted to elliptic trajectories.
- Initial-velocity mode edits the relative initial radius, speed, direction angle, inclination, and prograde/retrograde sense. The direction angle is measured from the outward radial direction: 0° outward, 90° tangential, 180° inward.
- The dialog uses invariant decimal notation (dot separator). Scenario validation and initial-state generation reject invalid combinations, including undefined periods and incompatible conic parameters.
- The candidate scenario is cloned, validated, and used to rebuild the idle engine. The existing scenario is retained if validation or rebuilding fails.
- Editing is disabled when the engine state does not correspond to the logical scenario, including checkpoint-loaded states.
- Editing resets the idle physical state to the scenario's generated initial conditions; it does not modify a running or paused simulation.
