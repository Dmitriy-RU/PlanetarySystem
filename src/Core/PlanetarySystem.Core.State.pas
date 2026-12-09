unit PlanetarySystem.Core.State;

interface

uses
  PlanetarySystem.Core.Types;

type
  TBodyInfo = record
    Id: TBodyId;
    Name: string;
    Kind: TBodyKind;
    ParentBodyId: TBodyId;
  end;

  TSystemState = class
  private
    function GetBodyCount: Integer;
  public
    TimeDays: TSimulationTimeDays;

    // Descriptive metadata is separated from numeric arrays used in physics.
    BodyInfo: TArray<TBodyInfo>;

    MassSolar: TArray<TMassSolar>;
    RadiusAU: TArray<TDistanceAU>;

    PositionXAU: TArray<TDistanceAU>;
    PositionYAU: TArray<TDistanceAU>;
    PositionZAU: TArray<TDistanceAU>;

    VelocityXAUPerDay: TArray<TVelocityAUPerDay>;
    VelocityYAUPerDay: TArray<TVelocityAUPerDay>;
    VelocityZAUPerDay: TArray<TVelocityAUPerDay>;

    procedure SetBodyCount(const ACount: Integer);
    function Validate(out AError: string): Boolean;

    property BodyCount: Integer read GetBodyCount;
  end;

implementation

uses
  System.SysUtils;

function TSystemState.GetBodyCount: Integer;
begin
  Result := Length(BodyInfo);
end;

procedure TSystemState.SetBodyCount(const ACount: Integer);
begin
  if ACount < 0 then
    raise EArgumentOutOfRangeException.Create('ACount');

  SetLength(BodyInfo, ACount);
  SetLength(MassSolar, ACount);
  SetLength(RadiusAU, ACount);

  SetLength(PositionXAU, ACount);
  SetLength(PositionYAU, ACount);
  SetLength(PositionZAU, ACount);

  SetLength(VelocityXAUPerDay, ACount);
  SetLength(VelocityYAUPerDay, ACount);
  SetLength(VelocityZAUPerDay, ACount);
end;

function TSystemState.Validate(out AError: string): Boolean;
var
  LCount: Integer;
begin
  AError := '';
  LCount := Length(BodyInfo);

  if (Length(MassSolar) <> LCount) or
     (Length(RadiusAU) <> LCount) or
     (Length(PositionXAU) <> LCount) or
     (Length(PositionYAU) <> LCount) or
     (Length(PositionZAU) <> LCount) or
     (Length(VelocityXAUPerDay) <> LCount) or
     (Length(VelocityYAUPerDay) <> LCount) or
     (Length(VelocityZAUPerDay) <> LCount) then
  begin
    AError := 'Body data arrays have different lengths.';
    Exit(False);
  end;

  Result := True;
end;

end.
