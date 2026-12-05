# Event Journal UI

The main window includes an event journal panel below the 2D system view.

## Event list

The list displays retained events in simulation-time order with:

- simulation time in days;
- event type;
- participating body names;
- separation in AU;
- relative speed in AU/day.

The panel refreshes from an engine snapshot during the existing UI refresh cycle. It does not inspect or access worker-owned state directly.

The list shows the latest 2,000 retained records to keep the interface responsive. The engine journal itself retains up to its configured capacity (currently 10,000).

## Filters

- Event type: all, gravitational encounters, or escape candidates.
- Body name: case-insensitive substring match against either participating body's name.

Filters affect only the visible list; they do not modify or clear the engine journal.

## Event details

Selecting a row displays the event's full details, including sequence number, simulation time, body names, separation, relative speed, and the event-specific influence fraction or specific orbital energy.

The journal is refreshed incrementally by checking the newest sequence number. The list is rebuilt only when new records arrive or a filter changes. If an event has been evicted from the bounded journal, its details are no longer available.

## Navigation limitation

Selecting an event does not rewind or reposition the simulation. The engine currently retains event records, not historical system-state checkpoints.
