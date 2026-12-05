# Simulation Event Journal

## Purpose

The simulation event journal is a bounded, thread-safe history of discrete events produced by the simulation. It is independent of the VCL interface and can be queried without exposing mutable internal storage.

This change introduces the event data model and storage only. Event detection and publication from the simulation worker are intentionally implemented as a separate step.

## Event data

Each `TSystemEvent` contains:

- a monotonically increasing sequence number;
- an event kind;
- simulation time in days;
- stable body IDs and display names for the involved bodies;
- separation and relative speed when applicable;
- the gravitational influence fraction when applicable;
- specific orbital energy when applicable.

Initial event kinds:

- `sekGravitationalEncounter` — a significant pair interaction;
- `sekEscapeCandidate` — a body whose state indicates a possible hyperbolic escape.

An escape candidate is not yet a confirmed permanent ejection. Confirmation requires additional trajectory checks over time and sufficient outward separation.

## Storage behavior

`TEventJournal` is a thread-safe bounded journal.

- The default capacity is 10,000 events.
- Capacity must be positive and can be selected by the owner.
- When full, adding an event discards the oldest entry.
- Sequence numbers are monotonically increasing and are not reset by `Clear`.
- `GetSnapshot` returns an independent array copy. Callers may inspect or modify the returned records without changing the journal.
- Strings are copied using managed-record assignment; raw memory moves are deliberately avoided.

The journal itself does not detect events, inspect simulation state, or depend on VCL. The simulation engine will own and populate it in the next integration step.

## Tests

The grouped Physics console test project covers:

- sequence assignment;
- snapshot independence, including managed strings;
- bounded capacity and oldest-entry eviction;
- clearing without sequence reset;
- rejection of a non-positive capacity.
