unit PlanetarySystem.Simulation.Checkpoint;

interface

uses
  PlanetarySystem.Core.State,
  PlanetarySystem.Simulation.Events,
  PlanetarySystem.Physics.Events.Encounters,
  PlanetarySystem.Simulation.Trajectories;

type
  TSimulationCheckpoint = class
  public
    State: TSystemState;
    ScenarioJSON: string;
    Events: TArray<TSystemEvent>;
    Trajectories: TTrajectorySnapshot;
    TrajectoryHistoryDays: Double;
    TrajectoryDistanceAU: Double;
    PreviousEncounters: TArray<TEncounter>;
    EscapeReported: TArray<Boolean>;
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
  TrajectoryHistoryDays := 1000.0;
  TrajectoryDistanceAU := 0.001;
end;

destructor TSimulationCheckpoint.Destroy;
begin
  State.Free;
  inherited;
end;

end.
