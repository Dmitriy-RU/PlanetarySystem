# Three-body orbital perturbations

The interactive demonstration contains one star and two massive planets. All three bodies participate in the direct Newtonian gravity calculation. The planets therefore perturb each other's motion and also accelerate the star.

## Initial configuration

The demonstration is intentionally synthetic rather than a copy of the Solar System:

- Star mass: 1 solar mass.
- Inner planet mass: 0.001 solar masses; initial star-relative distance: 1 AU.
- Outer planet mass: 0.0005 solar masses; initial star-relative distance: 1.6 AU.
- Both planets begin in the same plane on approximately circular, prograde trajectories.
- Initial positions and velocities are shifted so the system starts in its barycentric frame.

The initial velocities are two-body circular estimates. They are not an exact three-body equilibrium, so mutual perturbations begin immediately.

## Live diagnostics

The main form calculates osculating two-body elements for every non-central body relative to the most massive body. The displayed values are instantaneous diagnostics, not fixed orbital parameters. In a multi-body system the star-relative osculating semi-major axes and eccentricities can evolve even though the full Newtonian system is conservative.

The simulation uses the existing direct-gravity N-body calculation and Leapfrog KDK integrator. The demonstration uses a one-day integration step.

## Regression test

The three-body test integrates the same initial configuration for 200,000 one-day steps (about 548 simulated years). It verifies that both planets develop measurable changes in osculating semi-major axis and eccentricity, while checking bounded relative energy error and conservation of total linear and angular momentum.

The test is part of the existing `PlanetarySystemDirectGravityTests` console project. No separate test project is introduced.
