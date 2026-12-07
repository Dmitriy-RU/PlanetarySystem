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

## Checkpoints

The existing checkpoint Save/Load commands remain checkpoint operations. They are not scenario-file operations; scenario persistence is still a separate API and will be connected to document commands in a subsequent editor step.


## Creating the central star

- On an empty workspace, the context menu offers **Create central star...** while the scenario is empty and the simulation engine is idle.
- The dialog requests the star name, mass in solar masses, and physical radius in AU. Numeric values use a dot as the decimal separator.
- The star is created at the scenario's logical origin; the initial-state builder then produces the physical state and barycentric frame.
- Creating the star rebuilds the idle simulation engine from the scenario while preserving its current integration and visualization settings. Checkpoint-loaded systems cannot be modified through this command.
