# Gravitational Influence Screening

## Purpose

The encounter detector identifies pairs of non-central bodies whose mutual gravitational influence becomes significant relative to the background acceleration acting on either body. It evaluates both the current state and a short linear prediction.

The detector does not modify the system state, advance simulation time, change the integration step, or select a physical model. Its results are used by the simulation event layer to record close-approach events; they do not control playback speed.

## Influence measure

For a candidate pair A and B, the acceleration contribution from B acting on A is:

```text
a(A <- B) = G * mass(B) / distance(A, B)^2
```

The background acceleration is the sum of acceleration magnitudes from all other bodies acting on A, excluding B. The central body is included in this background. The same calculation is performed in the opposite direction.

To avoid unstable division when the background is very small, the pair's normalized influence is:

```text
influence = pair_acceleration / (pair_acceleration + background_acceleration)
```

The pair score is the larger of the two directional influence fractions. This is a magnitude-based comparison, not a ratio of resultant acceleration vectors, so vector cancellation does not create artificial spikes.

The detector predicts the pair's linear-motion closest-approach time within the requested horizon. It estimates the pair acceleration at that time using linearly extrapolated positions and compares it with the current background acceleration. Holding the background as a reference keeps the screening O(N^2) while still detecting a rapidly growing pair contribution over the short prediction horizon. A pair is returned when either its current or predicted influence fraction reaches the configured threshold.

## API

```pascal
Encounters := TEncounterDetector.DetectAccelerationInfluenceEncounters(
  State,
  CentralBodyIndex,
  InfluenceThreshold,
  HorizonDays);
```

The most massive body is normally supplied as the central body and is excluded from candidate pairs. Its acceleration contribution remains part of the background for every candidate body.

Each TEncounter contains:

- BodyIndexA and BodyIndexB: candidate body indices, with A less than B;
- CurrentDistanceAU and PredictedMinimumDistanceAU: current and linearly predicted pair separation;
- CurrentInfluenceFraction: current pair contribution relative to pair plus background acceleration;
- PredictedInfluenceFraction: the same measure at the predicted closest-approach time;
- TimeToClosestApproachDays: estimated time from the current state.

The influence threshold must be finite and between zero and one. The horizon must be finite and non-negative.

## Limitations

This is a low-cost screening heuristic, not a gravitational trajectory predictor. The prediction assumes constant relative velocity for the candidate pair. The pair acceleration is extrapolated to the predicted closest-approach time, while the background acceleration is held at its current value as a reference. It can therefore report false positives or miss encounters when gravitational curvature or rapid changes in the wider system are important.

The influence fraction measures the relative importance of one pair at an instant. It is not a direct measure of long-term orbital instability, collision probability, or energy exchange. The threshold must be calibrated against representative systems.

The implementation first computes the sum of acceleration magnitudes acting on each body in O(N^2), then screens all non-central pairs in O(N^2). The complete pass is therefore O(N^2), with O(N) temporary storage.
