# Simulation Engine

## Purpose

The simulation engine coordinates the physics integrator independently of VCL. It owns a private copy of the initial system state and advances it on a worker thread.

## Control model

- Create the engine from an initialized TSystemState.
- Call Start(timeStepDays) once.
- The worker advances the state using TLeapfrogIntegrator.
- The worker advances continuously with the configured fixed integration step until Stop is requested or a future model-defined terminal event occurs.
- Pause, Resume, and Stop control the worker.
- Status, CompletedSteps, and ErrorMessage expose progress.
- GetSnapshot returns a deep copy that can be read by the UI without sharing mutable arrays with the worker.
- TargetSimulationDaysPerSecond controls simulated time per real second. Zero means unlimited speed. A positive value paces each integration step according to its actual simulated duration; changing this value never changes the physical integration time step.
- Pacing uses cumulative high-resolution-counter deadlines rather than restarting the timing interval after every wake-up. This prevents scheduler latency from accumulating as long-term speed drift.
- The engine requests 1 ms Windows timer resolution while it exists so millisecond-scale pacing targets are practical. Actual achieved speed can still differ slightly because of OS scheduling; the UI reports measured model days per real second alongside the target.

## Threading contract

The worker owns the live simulation state. A critical section protects state publication and metadata. Each integration step is performed on a private working copy outside the lock; a successful step is then atomically published. Snapshot requests therefore do not wait for the full physics calculation and cannot observe partially updated arrays.

No VCL classes or UI callbacks are used. A VCL layer can poll status and request snapshots using a timer, while all physics calculations remain on the worker thread.

## Limitations

- One engine instance runs one simulation and can be started only once.
- The time step is fixed throughout the run. There is no simulation-time horizon or automatic completion based on elapsed model time.
- There is no automatic adaptive step selection or automatic checkpoint schedule yet. Manual checkpoints are versioned JSON files containing the full system state, retained event journal, integration step size, completed-step count, playback target, and event-detector continuation data. The worker publishes each completed integration step under the engine lock; checkpoint capture takes that same lock and copies the committed state, so it does not need to pause the simulation. JSON is written to a temporary file and atomically replaces the destination only after the write succeeds.
- Stop is cooperative: an integration step already in progress is allowed to finish, but its result is discarded if stop was requested before publication.
