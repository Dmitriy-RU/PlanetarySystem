# Scenario initial-state generation

`TScenarioInitialStateBuilder.Build` converts a validated logical `TScenario`
into a new `TSystemState`. The caller owns the returned state. The scenario is
not modified, and the builder has no dependency on the simulation engine.

## Body placement

- The central star is the root reference body.
- Planets, dwarf planets, asteroids, comets and other independent bodies are
  placed relative to the central star.
- Natural satellites are placed relative to their parent planet. Their
  resulting inertial position and velocity include the parent's state.
- Satellite placement is resolved in a separate pass, so it does not depend on
  the order in which bodies appear in the scenario collection.
- Each orbital calculation uses the combined mass of the primary and orbiting
  body in the gravitational parameter.

## Orbital frame

The orbital plane is rotated by the argument of periapsis and then by the
inclination about the inertial X axis. The current scenario model does not yet
contain longitude of the ascending node, so that angle is fixed at zero. This
is a deliberate coordinate convention, not a claim that all real orbits share
the same node.

For Keplerian input, the builder derives the conic parameters from the selected
size mode (semi-major axis, period, periapsis, apoapsis, or both apsides), then
uses the true anomaly to calculate relative position and velocity. Elliptic,
parabolic and hyperbolic conics are supported when the selected true anomaly
is in the physical range.

For initial-velocity input, the body starts at the configured radius on the
positive X axis of its orbital plane. Direction angle is measured from the
outward radial direction: 0 degrees is outward, 90 degrees is tangential and
180 degrees is inward. The prograde flag selects the sign of the tangential
component.

## Reference frame of the generated system

After all relative orbits are composed, the builder subtracts the system
center-of-mass position and center-of-mass velocity from every body. The
returned state is therefore barycentric: total mass-weighted position and
total linear momentum are zero up to floating-point rounding.

The builder sets simulation time to zero and copies body IDs, names, kinds,
masses and physical radii from the scenario. It does not create trajectories,
events, checkpoint data, or editor metadata.
