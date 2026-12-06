# Simulation checkpoints

## Manual save and restore

The **Save** command writes a complete simulation checkpoint to a `.psim.json` file. The **Load** command restores a checkpoint into a new idle engine. Loading is refused while the current engine is running or paused; stop it first.

The current version 3 checkpoint contains:

- simulation time and every body's stable ID, name, kind, mass, radius, position, and velocity;
- the retained event journal, including sequence numbers;
- the configured integration step;
- completed integration-step count and target playback rate;
- the event detector's active encounter set and per-body escape-report flags.

The JSON format stores 64-bit body IDs, event sequence numbers, and step counts as decimal strings to avoid loss of integer precision.

## Consistent capture

The worker computes a step on a private working state. It publishes the completed state, updates the event detector, and increments the completed-step count while holding the engine lock. Checkpoint capture takes that same lock and copies the state and event metadata. Therefore the checkpoint represents one committed integration boundary and does not require pausing the worker.

Serialization and disk I/O happen after the in-memory copy has been made. The simulation may continue while the JSON file is written.

## File safety

The serializer writes a temporary file in the destination directory and then replaces the destination with a Windows atomic rename. If serialization or writing fails, the previous checkpoint file is left intact.

The file has an explicit format identifier and version. Unknown versions are rejected rather than being partially interpreted.

## Restore behavior

A loaded checkpoint creates a fresh idle engine. Press **Start** to continue. The checkpoint restores the integration step and simulation state. There is no simulation-time horizon; after loading, press **Start** to continue until the user stops the simulation or a future model-defined terminal event occurs.

The diagnostic reference values are initialized from the restored state, so energy and momentum drift are measured from the moment of loading. View zoom and window placement remain application settings and are not part of a simulation checkpoint.

Automatic checkpoint scheduling and checkpoint rotation are intentionally deferred. They will use the same capture and serialization path introduced here.
