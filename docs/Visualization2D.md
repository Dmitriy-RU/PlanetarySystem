# 2D System View

## Purpose

The VCL view displays a snapshot of the system state and a short history of each body's recent positions. It is a presentation component and does not perform physics calculations.

## Interaction

- Left mouse drag pans the camera.
- Mouse wheel zooms around the cursor position.
- Reset view returns the camera to the origin and its default scale.
- Bodies are colored by TBodyKind and labeled by metadata name in small systems.
- The view displays recent motion trails for systems with up to 2,000 bodies. Trail memory is bounded to approximately 250,000 stored points; trail history is shortened as body count grows. Trails are disabled above 2,000 bodies to avoid excessive GDI draw calls.

## Live update

The main form polls TSimulationEngine.GetSnapshot on a 33 ms timer. The returned state is copied into the view and immediately released. The simulation worker never calls VCL code and does not wait for painting.

## Current demo

The initial scene contains a two-body Sun–Earth system initialized in an approximately circular barycentric orbit. Start advances the model with a 0.5-day physical step and a target execution rate of 60 steps per second. The target rate affects only wall-clock pacing, not the physical time step.

## Scope

This is the initial 2D presentation layer. It does not yet include 3D rendering, orbit prediction, selectable bodies, object property panels, or loading arbitrary system files. The motion trail is sampled from published simulation snapshots, so it represents the displayed history rather than a mathematically reconstructed full orbit.


## Reference body

- Right-click a body in the object tree and choose **Center visualization here** to display the system in coordinates relative to that body.
- The selected reference body is placed at the center of the workspace. Current body positions and historical trajectories are translated relative to the reference body's position at the corresponding time.
- Selecting a star uses the system-scale default zoom; selecting another body switches to a close-up scale suitable for inspecting nearby satellites. The mouse wheel remains available for further zooming.
- This setting affects visualization only. It does not modify physical positions, velocities, the simulation state, or gravitational calculations.
