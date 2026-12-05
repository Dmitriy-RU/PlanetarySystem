# Close-Approach Detection

## Purpose

The encounter detector identifies body pairs that are either already within a configured separation threshold or are predicted to pass within that threshold during a finite prediction horizon.

The detector is part of the physics event layer. It does not modify the system state, advance simulation time, change the integration step, or select a physical model.

## Screening model

For each unordered pair of bodies, the detector forms relative position and velocity vectors:

- r = positionB - positionA
- v = velocityB - velocityA

It estimates the time of closest approach under constant relative velocity:

```text
t = clamp(-dot(r, v) / dot(v, v), 0, horizon)
```

If relative velocity is zero, the estimated closest-approach time is zero. The predicted separation is the length of r + v * t.

A pair is returned when its current separation or its predicted separation is less than or equal to the configured detection distance.

## API

```pascal
Encounters := TEncounterDetector.Detect(
  State,
  DetectionDistanceAU,
  HorizonDays);
```

Each TEncounter contains:

- BodyIndexA and BodyIndexB: indices in the supplied state, with A less than B;
- CurrentDistanceAU: current pair separation;
- PredictedMinimumDistanceAU: minimum separation estimated within the horizon;
- DetectionDistanceAU: threshold used for this pair;
- TimeToClosestApproachDays: estimated time from the current state.

The detection distance must be finite and positive. The horizon must be finite and non-negative. Invalid state arrays and non-finite relative position or velocity values are rejected.

## Important limitations

This is a linear-motion screening estimate, not an N-body trajectory prediction. It ignores gravitational acceleration during the prediction horizon. Consequently:

- it is suitable as an inexpensive first screening stage;
- it can report false positives when gravity bends the trajectory away;
- it can miss encounters when gravitational focusing bends a trajectory toward another body;
- its horizon and distance threshold must be selected conservatively for the population and integration regime.

A later refinement can use acceleration-aware prediction, orbital geometry, Hill-radius criteria, and adaptive re-evaluation. The current detector is deliberately independent of the integrator and simulation engine so it can be tested and refined without changing established integration behavior.

The implementation currently checks every pair and therefore has O(N²) complexity. Spatial hierarchies or candidate-pair caches are future optimizations for large populations.


## Mutual Hill-radius screening

The UI can use `DetectMutualHillEncounters` to screen pairs of orbiting bodies against a pair-specific distance threshold. The most massive body is supplied as the central body and is excluded from candidate pairs.

For each remaining pair, the mutual Hill radius is estimated from the mean current distance of both bodies to the central body:

```text
R_H = a_mean * ((m1 + m2) / (3 * M_central))^(1/3)
D_detection = multiplier * R_H
```

The same constant-relative-velocity prediction is evaluated against that pair's threshold. The returned encounter includes `DetectionDistanceAU`, allowing a caller to estimate how deep the predicted approach is relative to the screening boundary.

This remains a broad-phase heuristic. It assumes one dominant central body and does not replace an acceleration-aware encounter predictor. The Hill-radius threshold is intended for playback awareness and conservative screening, not collision detection.
