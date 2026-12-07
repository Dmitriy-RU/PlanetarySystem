# Scenario file format

Scenario files use the JSON format identifier `PlanetarySystemScenario`
and an independent integer format version. Version 1 stores only the logical
scenario model; it is not a simulation checkpoint.

The document contains:

- `Version`: scenario file format version
- `NextObjectId`: next identifier to allocate, preserving stable IDs after load
- `CentralStarId`: ID of the central star, or zero for an empty scenario
- `Notes`: scenario memo text
- `Groups`: ordered group records with ID, name and group kind
- `Bodies`: ordered body records with ID, name, kind, mass, physical radius,
  group ID, parent body ID and the complete orbital input record

All unsigned 64-bit identifiers are encoded as decimal JSON strings so they
remain exact in tools that represent JSON numbers as IEEE-754 doubles.
Physical quantities are JSON numbers and are read using invariant numeric
formatting.

## API

- `TScenario.ToJSON` serializes a validated in-memory scenario model.
- `TScenario.FromJSON` constructs and validates a scenario from JSON text.
- `SaveScenarioToFile` writes UTF-8 JSON through a temporary file and an
  atomic replace operation.
- `LoadScenarioFromFile` reads a scenario file and returns a newly owned
  `TScenario`.

The caller owns the object returned by `LoadScenarioFromFile`. Loading rejects
unknown format versions, missing or malformed fields, invalid enum values,
invalid IDs and relationships, and any scenario that fails model validation.

Checkpoint persistence remains independent. A scenario file does not contain
Cartesian coordinates, velocities, simulation time, events, trajectories or
checkpoint settings. Generated initial state is rebuilt from the scenario.
