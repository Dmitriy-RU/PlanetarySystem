# Osculating orbital elements

The orbital-elements calculator derives the instantaneous two-body osculating orbit of one body relative to another. It uses relative position and velocity and the gravitational parameter:

`mu = G * (Mcentral + Morbiting)`

Distances are in AU, time in days, masses in solar masses, and angular values are returned in radians. The caller selects the central body. The result describes the two-body conic matching the current relative state; in an N-body system it is not an invariant orbit and changes as perturbations act.

## Returned values

- Semi-major axis `a` (AU), when finite and defined. It is positive for elliptic orbits and negative for hyperbolic orbits.
- Eccentricity `e`.
- Inclination `i`, longitude of ascending node `Omega`, and argument of periapsis `omega`, in radians.
- Orbital period `T` (days), only for elliptic orbits.
- Periapsis distance (AU), for all non-radial conic trajectories.
- Apoapsis distance (AU), only for elliptic orbits.

## Conic classification

The sign of specific orbital energy classifies the conic as elliptic, parabolic, or hyperbolic. A small relative energy tolerance is used around zero to avoid unstable classification from floating-point roundoff. For a parabolic result, semi-major axis and period are undefined. Hyperbolic and parabolic trajectories have no apoapsis.

## Degenerate orientations

For an equatorial orbit, the ascending node is undefined and its longitude is set to zero. For a circular orbit, the periapsis direction is undefined and its argument is set to zero. Radial trajectories are rejected because their orbital plane and angular elements are undefined.

## Scope

This is a two-body element calculator, not an N-body orbital propagator. It does not assume that calculated elements remain constant during simulation and does not modify the system state. The current 2D UI displays the first non-central body relative to the most massive body as a live diagnostic.
