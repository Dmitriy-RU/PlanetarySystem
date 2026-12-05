unit PlanetarySystem.Simulation.Events;

interface

uses
  System.SyncObjs,
  PlanetarySystem.Core.Types;

type
  TSystemEventKind = (
    sekGravitationalEncounter,
    sekEscapeCandidate
  );

  // Immutable event data captured from a simulation state.
  // Fields not relevant to a particular event kind are zero or empty.
  TSystemEvent = record
    Sequence: UInt64;
    Kind: TSystemEventKind;
    TimeDays: TSimulationTimeDays;
    BodyIdA: TBodyId;
    BodyIdB: TBodyId;
    BodyNameA: string;
    BodyNameB: string;
    DistanceAU: TDistanceAU;
    RelativeSpeedAUPerDay: TVelocityAUPerDay;
    InfluenceFraction: Double;
    SpecificOrbitalEnergyAU2PerDay2: Double;
  end;

  // Thread-safe, bounded, append-only event history. When capacity is reached,
  // the oldest event is discarded. Sequence numbers remain monotonic.
  TEventJournal = class
  private
    FLock: TCriticalSection;
    FEvents: TArray<TSystemEvent>;
    FCapacity: Integer;
    FNextSequence: UInt64;
    function GetCount: Integer;
  public
    constructor Create(const ACapacity: Integer = 10000);
    destructor Destroy; override;

    function Add(const AEvent: TSystemEvent): UInt64;
    function GetSnapshot: TArray<TSystemEvent>;
    procedure RestoreSnapshot(const AEvents: TArray<TSystemEvent>);
    procedure Clear;

    property Count: Integer read GetCount;
    property Capacity: Integer read FCapacity;
  end;

implementation

uses
  System.SysUtils,
  System.Math;

constructor TEventJournal.Create(const ACapacity: Integer);
begin
  inherited Create;
  if ACapacity <= 0 then
    raise EArgumentOutOfRangeException.Create('ACapacity must be positive.');
  FLock := TCriticalSection.Create;
  FCapacity := ACapacity;
  FNextSequence := 1;
end;

destructor TEventJournal.Destroy;
begin
  FEvents := nil;
  FLock.Free;
  inherited;
end;

function TEventJournal.Add(const AEvent: TSystemEvent): UInt64;
var
  I: Integer;
  LEvent: TSystemEvent;
begin
  FLock.Acquire;
  try
    LEvent := AEvent;
    LEvent.Sequence := FNextSequence;
    Inc(FNextSequence);

    if Length(FEvents) = FCapacity then
    begin
      // Assign records individually: Move is unsafe for managed strings.
      for I := 1 to High(FEvents) do
        FEvents[I - 1] := FEvents[I];
      FEvents[High(FEvents)] := LEvent;
    end
    else
    begin
      SetLength(FEvents, Length(FEvents) + 1);
      FEvents[High(FEvents)] := LEvent;
    end;

    Result := LEvent.Sequence;
  finally
    FLock.Release;
  end;
end;

function TEventJournal.GetSnapshot: TArray<TSystemEvent>;
begin
  FLock.Acquire;
  try
    Result := Copy(FEvents, 0, Length(FEvents));
  finally
    FLock.Release;
  end;
end;

procedure TEventJournal.RestoreSnapshot(const AEvents: TArray<TSystemEvent>);
var
  I, FirstIndex: Integer;
  MaxSequence: UInt64;
begin
  FLock.Acquire;
  try
    FirstIndex := Max(0, Length(AEvents) - FCapacity);
    FEvents := nil;
    SetLength(FEvents, Length(AEvents) - FirstIndex);
    MaxSequence := 0;
    for I := FirstIndex to High(AEvents) do
    begin
      FEvents[I - FirstIndex] := AEvents[I];
      if AEvents[I].Sequence > MaxSequence then
        MaxSequence := AEvents[I].Sequence;
    end;
    if MaxSequence = High(UInt64) then
      raise ERangeError.Create('Event sequence number is exhausted.');
    FNextSequence := MaxSequence + 1;
  finally
    FLock.Release;
  end;
end;

procedure TEventJournal.Clear;
begin
  FLock.Acquire;
  try
    FEvents := nil;
  finally
    FLock.Release;
  end;
end;

function TEventJournal.GetCount: Integer;
begin
  FLock.Acquire;
  try
    Result := Length(FEvents);
  finally
    FLock.Release;
  end;
end;

end.
