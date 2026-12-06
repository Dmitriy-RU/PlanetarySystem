# Configuration Parameters Inventory

> Status: draft for review. This document is an inventory, not an implementation specification.
>
> Scope: identify hard-coded values and existing settings that may later become configurable. No calculation, algorithm, default value, or runtime behavior is to be changed as part of this inventory.

## 1. Principles

1. Preserve all current default values when a parameter is moved into configuration.
2. Do not change formulas, operation order, integration method, event detection, or numerical safeguards while extracting parameters.
3. Distinguish user-facing settings from internal constants and technical limits.
4. Record units, valid ranges, defaults, and compatibility behavior before exposing a parameter.
5. A value being numeric or declared as a constant does not automatically make it a user setting.
6. This list is preliminary. Verify every value and source location against the current source before implementation.

## 2. Classification

| Class | Meaning | Normally user-editable? |
|---|---|---|
| Physical constants | Constants defining the physical unit system or physical laws | No |
| Numerical method parameters | Integration step, tolerances, solver options | Some |
| Event detection parameters | Thresholds and prediction horizons used to detect/report events | Often |
| Trajectory history parameters | Retention, sampling distance, curvature criteria and capacity | Often |
| Visualization parameters | View scale, zoom behavior, update cadence, labels | Often |
| Interface layout parameters | Window sizes, panel dimensions, column widths and offsets | Usually through UI/layout persistence |
| Technical limits | Queue, memory, collection, file-format and safety limits | Usually no |
| Demo/scenario data | Initial bodies, masses, radii, orbital elements and initial conditions | Prefer scenario configuration |

## 3. Existing configuration

These parameters already have settings or persistence logic and should be reviewed before designing a new configuration layer.

| Parameter | Current/default value | Unit | Source / area | Notes |
|---|---:|---|---|---|
| Trajectory history duration | 1000 | days | Trajectory settings / Simulation | Existing setting; verify exact property and validation |
| Minimum distance between recorded trajectory points | 0.001 | AU | Trajectory settings / trajectory history | Existing setting; verify exact property and validation |
| Maximum accepted history duration | 10,000,000 | days | Trajectory settings validation | Technical validation bound; not necessarily a user preference |
| Maximum accepted sampling distance | 1000 | AU | Trajectory settings validation | Technical validation bound |
| Maximum total stored trajectory points | 500,000 | points | Trajectory history store | Capacity limit |
| Maximum trajectory points restored from checkpoint | 500,000 | points | Checkpoint persistence | Should be consistent with storage capacity |

**Review questions**
- Should the two 500,000-point limits be represented by one shared constant?
- Should validation limits be documented separately from normal UI ranges?
- Which settings are persisted in the general settings JSON and which belong in simulation checkpoints?

## 4. Simulation and integration

| Parameter / value | Current value | Unit | Source / area | Initial recommendation |
|---|---:|---|---|---|
| Default integration time step | 0.01 | days | Simulation engine / startup configuration | Candidate for simulation settings |
| Demo simulation duration | 100,000 | years | MainForm demo setup | Scenario/run parameter, not a physical constant |
| Playback target rate | Controlled by speed slider | days/s | Simulation engine / MainForm | Already user-controlled; preserve current behavior |
| Unlimited playback target | 0 (special meaning) | days/s | Simulation engine | Document semantics; do not convert to a finite value |

The integrator currently uses Leapfrog KDK. Numerical safeguards and validation checks inside the integrator are implementation details unless a later, separate design decision explicitly exposes them.

## 5. Event detection and event journal

| Parameter / value | Current value | Unit | Source / area | Initial recommendation |
|---|---:|---|---|---|
| Gravitational influence threshold passed to encounter detector | 0.01 | dimensionless fraction | Simulation engine / ProcessDynamicEvents | Candidate for event-detection settings |
| Encounter prediction horizon passed by engine | 0.0 | days | Simulation engine / ProcessDynamicEvents | Currently no future prediction horizon in this call; confirm intended semantics before exposing |
| Event journal capacity | 10,000 | events | Simulation.Events / TEventJournal constructor default | Technical/history setting; potentially configurable |
| Maximum event rows shown in UI | 2,000 | rows | Event journal UI | Presentation limit; distinct from journal capacity |
| Pause on gravitational encounter | Boolean | — | Simulation engine / settings | Existing behavioral option |
| Pause on escape candidate | Boolean | — | Simulation engine / settings | Existing behavioral option |

The event detector's threshold and prediction horizon affect event reporting, not the physical integration itself. Changing them must not affect the calculated trajectory.

## 6. Trajectory history algorithm

| Parameter / value | Current value | Unit | Source / area | Initial recommendation |
|---|---:|---|---|---|
| History duration | 1000 | days | Trajectory settings | Existing setting |
| Minimum distance between stored points | 0.001 | AU | Trajectory settings | Existing setting |
| Curvature tolerance factor | 0.1 (10% of the distance setting) | dimensionless | Trajectory history sampling | Candidate for advanced trajectory settings |
| Total point capacity | 500,000 | points | Trajectory history store | Technical limit; possibly configurable only after memory analysis |
| Degenerate-segment protection threshold | 1e-30 | squared distance / implementation-specific | Trajectory history geometry | Internal numerical safeguard; verify exact expression and units |

The adaptive history mechanism uses distance and deviation from the continuation of the previous segment to decide whether to record a point. Any future extraction must preserve the exact decision logic and defaults.

## 7. Visualization

The following values were identified as candidates during the initial source scan. Confirm exact source locations and whether each is still active before implementation.

| Parameter / value | Candidate current value | Unit | Initial recommendation |
|---|---:|---|---|
| Initial 2D view scale | 180 | pixels/AU | Visualization setting |
| Mouse-wheel zoom multiplier | 1.2 | dimensionless | Visualization setting |
| Minimum view scale | 1 | pixels/AU | Technical/UI bound |
| Maximum view scale | 200,000 | pixels/AU | Technical/UI bound |
| Maximum number of body labels | 300 | bodies | Visualization/performance setting |
| UI refresh interval | 33 | ms | Visualization setting; do not confuse with physical integration step |
| Screen-coordinate safety clamp | ±1,000,000 | pixels | Technical safeguard |

The UI refresh interval must remain independent of the physical integration step and simulation playback target rate.

## 8. Physical constants and unit conversions

Physical constants belong in the physical model and should not be exposed as ordinary user preferences.

| Constant | Current source of truth | Recommendation |
|---|---|---|
| Gravitational constant in AU³ / solar mass / day² | `GravitationalConstantAU3PerSolarMassDay2` in Core types | Keep centralized and immutable in normal settings |
| Mathematical constants such as π | RTL / `System.Math` | Do not duplicate or expose |
| Unit conversion factors | Core types / conversion helpers | Keep centralized; document units |

Do not introduce a second copy of a physical constant in the settings subsystem.

## 9. Numerical safeguards and algorithmic tolerances

The initial scan found values in this category, but their exact locations and meanings need a source-level pass before this table can be considered complete.

| Candidate value | Area | Recommendation |
|---|---|---|
| 1e300 | Encounter detection / acceleration validation | Internal overflow/safety bound |
| 1e-300 | Encounter detection / distance validation | Internal underflow/division safety bound |
| 1e-12 | Orbital element calculations | Numerical tolerance; keep internal unless a documented advanced-accuracy mode is designed |
| Zero-distance and non-finite checks | Gravity, integrator, encounter detection and diagnostics | Correctness safeguards; not settings |
| Positive time-step validation | Leapfrog integrator | Correctness constraint; not a preference |

These values must not be changed merely as part of configuration extraction.

## 10. Window placement and interface layout

Window placement and panel layout are a separate category from simulation settings.

| Parameter / value | Candidate current value | Recommendation |
|---|---:|---|
| Minimum visible window area | 100 × 80 px | Keep as recovery/safety rule |
| Minimum window size | 320 × 200 px | Interface constraint |
| Maximum window size | 10,000 × 10,000 px | Interface safety bound |
| Panel dimensions, column widths, offsets and spacing | Various | Prefer existing layout persistence or UI-specific settings |

The existing JSON-based window placement persistence should remain separate from physical simulation parameters unless a unified settings file is explicitly chosen.

## 11. Demo system and scenario data

Values used to create the demonstration planetary system are scenario data, not global application settings.

The initial source scan identified the following categories:
- Body count and body identifiers/names.
- Masses and radii.
- Initial positions and velocities.
- Orbital semi-major axes and eccentricities.
- Initial orbital phases and orientations.

Recommendation: keep these in a named scenario/system definition. Do not mix them with global preferences such as window layout, display scale, or event journal visibility.

## 12. Proposed configuration groups

Provisional grouping for a future settings model:

| Group | Contents |
|---|---|
| Simulation | Default integration step and run-level defaults |
| Events | Encounter influence threshold, prediction horizon, event journal capacity and event-triggered pause options |
| Trajectories | History duration, minimum sampling distance and (if approved) curvature tolerance |
| Visualization | View scale, zoom multiplier, label limits and refresh interval |
| Interface | Window placement and other persisted layout state |
| Scenario | Initial system bodies and orbital parameters; preferably stored independently from user preferences |
| Internal constants | Physical constants, numerical safeguards and hard safety limits; not ordinary user-editable settings |

The grouping is provisional. The exact JSON schema, file location, versioning and migration policy must be decided before implementation.

## 13. Compatibility and implementation constraints

When parameters are eventually moved into settings:

1. Missing JSON fields must receive the exact current defaults.
2. Existing settings files must continue to load.
3. Existing checkpoint files must continue to load; checkpoint data and user preferences must not be conflated.
4. Changing a visualization setting must not change the physical state.
5. Changing an event-detection setting may change which events are recorded, but must not change the physical integration.
6. Changing trajectory-history settings may change stored/displayed history, but must not change the physical integration.
7. No formulas, arithmetic order, integrator behavior or physical constants may be changed as part of a settings-only PR.
8. Each extraction should be isolated in a small PR and tested against the previous default behavior.

## 14. Items requiring review

Please edit this list and mark each item as:
- `[KEEP]` — leave as an internal constant.
- `[SETTING]` — expose as a user setting.
- `[SCENARIO]` — move to scenario/system definition.
- `[TECHNICAL]` — retain as an internal limit, but document it.
- `[VERIFY]` — source location, value, units or semantics need further verification.

| Item | Decision | Comments |
|---|---|---|
| Integration time step | [VERIFY] | |
| Demo simulation duration | [VERIFY] | |
| Encounter influence threshold | [VERIFY] | |
| Encounter prediction horizon | [VERIFY] | |
| Event journal capacity | [VERIFY] | |
| UI event-row limit | [VERIFY] | |
| Trajectory history duration | [VERIFY] | |
| Trajectory sampling distance | [VERIFY] | |
| Trajectory curvature tolerance | [VERIFY] | |
| Trajectory point capacity | [VERIFY] | |
| Visualization scale and zoom | [VERIFY] | |
| Visualization refresh interval | [VERIFY] | |
| Body-label limit | [VERIFY] | |
| Window/layout limits | [VERIFY] | |
| Demo system parameters | [VERIFY] | |
| Physical constants | [KEEP] | |
| Numerical safety thresholds | [KEEP] | |
