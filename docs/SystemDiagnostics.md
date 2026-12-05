# System diagnostics

`TSystemDiagnostics.Calculate` evaluates the instantaneous conserved quantities of a system using the same Newtonian point-mass model as the direct gravity calculator.

## Quantities and units

| Quantity | Definition | Unit |
|---|---|---|
| Kinetic energy | `sum(0.5 * m[i] * dot(v[i], v[i]))` | solar-mass * AU^2 / day^2 |
| Potential energy | `-sum(i<j, G*m[i]*m[j]/distance(i,j))` | solar-mass * AU^2 / day^2 |
| Total energy | kinetic + potential | solar-mass * AU^2 / day^2 |
| Linear momentum | `sum(m[i] * v[i])` | solar-mass * AU / day |
| Angular momentum | `sum(cross(r[i], m[i]*v[i]))` | solar-mass * AU^2 / day |

Each gravitational pair contributes to potential energy exactly once. Zero-mass test particles contribute neither kinetic nor potential energy nor momentum, matching their role in the current gravity model.

## Interpretation

For an isolated Newtonian system, total energy, linear momentum and angular momentum are conserved. Leapfrog KDK does not keep the ordinary instantaneous energy exactly constant: its energy error should remain bounded and oscillatory for a suitable fixed step. Linear and angular momentum should remain constant to floating-point precision for the pairwise central-force implementation.

The diagnostics are measurements, not corrections. They do not modify the state, adapt the time step, or compensate for integration error. The current UI reports signed relative total-energy change against the initial state, plus the absolute drift magnitudes of total linear and angular momentum relative to the initial state.

The relative energy change is undefined when the initial total energy is effectively zero; the UI reports `n/a` in that case.

## Validation

The physics test runner checks known analytic values and a long two-body circular-orbit integration. The orbit test verifies bounded relative energy error and conservation of linear and angular momentum over 5,000 Leapfrog steps.
