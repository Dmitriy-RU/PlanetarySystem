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

The simulation uses the existing direct-gravity N-body calculation and Leapfrog KDK integrator. The three-body regression test uses a one-day integration step; the VCL demonstration currently uses a half-day integration step.

## Regression test

The three-body test integrates the same initial configuration for 200,000 one-day steps (about 548 simulated years). It verifies that both planets develop measurable changes in osculating semi-major axis and eccentricity, while checking bounded relative energy error and conservation of total linear and angular momentum.

The test is part of the existing `PlanetarySystemDirectGravityTests` console project. No separate test project is introduced.


## Crossing-asteroid demonstration

The current VCL initial system contains a star, two main planets, and two low-mass asteroids.

Both asteroids use an initial osculating ellipse with semi-major axis 1.3 AU and eccentricity 0.5. Their periapsis and apoapsis distances are 0.65 AU and 1.95 AU, so both orbital paths cross the nominal 1.0 AU and 1.6 AU orbital radii of the two main planets. The two asteroid ellipses have different apsidal directions and initial phases.

Each asteroid has a non-zero mass of 1e-10 solar masses and is included in the direct gravitational calculation. The initial five-body configuration is shifted to its barycentric position and velocity.

The crossing geometry is intentional: it provides a repeatable demonstration scenario for monitoring changes in pairwise gravitational influence and adaptive playback slowdown. Orbit crossing does not imply an immediate close encounter; the bodies may pass through the crossing locations at different times. The initial elements are approximate osculating elements, not fixed paths.
