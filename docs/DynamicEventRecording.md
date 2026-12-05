# Dynamic Event Recording

## Event sampling

The simulation engine evaluates dynamic events after each successful Leapfrog integration step and before publishing the new state. Event recording therefore does not depend on VCL timer refreshes, rendering frequency, or playback pacing.

The engine owns a bounded `TEventJournal`. Clients can read the retained history through `GetEventsSnapshot` and inspect the current number of retained entries through `EventCount`.

## Gravitational encounters

The engine uses the existing acceleration-influence detector with:

- the most massive body treated as the central body;
- an influence threshold of 1%;
- a zero-day prediction horizon, so only the current integrated state is evaluated.

An event is recorded when a pair enters the detected set. A pair that remains above the threshold does not generate a new record on every step. It can generate another event after it leaves the detected set and later re-enters.

The central body is excluded from encounter pairs by the existing detector, but it remains part of the background acceleration. This event type currently records significant interactions between non-central bodies.

Each record includes simulation time, both body IDs and names, current separation, relative speed, and current influence fraction.

## Escape candidates

For each non-central body, the engine calculates two-body specific orbital energy relative to the most massive body:

`epsilon = v_rel^2 / 2 - G (M_c + m) / r`

A candidate is recorded when the specific energy is positive and the radial motion is outward. Each body is reported at most once per engine run.

This is deliberately named an *escape candidate*. Positive two-body energy in a multi-body system is not, by itself, proof of permanent ejection. Confirmation would require checking that the body continues to recede and remains unbound over a suitable interval.

## Performance and limitations

- Encounter screening runs once per physical integration step and is independent of playback speed.
- The current detector is O(N^2). Running it at every step can become expensive for large body counts; a broad-phase spatial index or incremental candidate list will be needed at scale.
- Sampling after each completed step cannot reconstruct an encounter that occurs entirely between two integration states. A sufficiently small physical time step or adaptive integration is still required.
- The event diagnostic path is isolated from integration: a detector validation failure does not invalidate an otherwise successful physical step.
- The journal is bounded. The oldest records are discarded after capacity is reached.
