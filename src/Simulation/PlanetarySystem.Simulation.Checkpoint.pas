unit PlanetarySystem.Simulation.Checkpoint;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Physics.Events.Encounters;

type
  TSimulationCheckpoint = class
  public
    State: TSystemState;
    Events: TArray<TSystemEvent>;
    PreviousEncounters: TArray<TEncounter>;
    EscapeReported: TArray<Boolean>;
    EndTimeDays: Double;
    TimeStepDays: Double;
    CompletedSteps: UInt64;
    TargetSimulationDaysPerSecond: Double;
    constructor Create;
    destructor Destroy; override;
  end;

implementation

constructor TSimulationCheckpoint.Create;
begin
  inherited Create;
  State := TSystemState.Create;
end;

destructor TSimulationCheckpoint.Destroy;
begin
  State.Free;
  inherited;
end;

end.
