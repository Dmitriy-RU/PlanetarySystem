unit PlanetarySystem.Physics.Integrators.Leapfrog;

interface

uses
  PlanetarySystem.Core.State;

type
  TLeapfrogIntegrator = class sealed
  public
    // Advances the complete system by a positive number of days.
    // The source state is changed only after both gravity evaluations succeed.
    class procedure Step(const AState: TSystemState; const ATimeStepDays: Double); static;
  end;

implementation

uses
  System.Math,
  System.SysUtils,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Physics.Gravity.Direct;

function IsFiniteValue(const AValue: Double): Boolean;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

class procedure TLeapfrogIntegrator.Step(
  const AState: TSystemState; const ATimeStepDays: Double);
var
  Count, I: Integer;
  HalfStep, NewTime: Double;
  FirstAcceleration, SecondAcceleration: TArray<TVector3D>;
  HalfVelocity, NewPosition, NewVelocity: TArray<TVector3D>;
  TempState: TSystemState;
  ErrorText: string;
begin
  if AState = nil then
    raise EArgumentNilException.Create('AState');

  if not IsFiniteValue(ATimeStepDays) or (ATimeStepDays <= 0.0) then
    raise EArgumentOutOfRangeException.Create('ATimeStepDays must be finite and positive.');

  if not IsFiniteValue(AState.TimeDays) then
    raise EArgumentException.Create('System time must be finite.');

  if not AState.Validate(ErrorText) then
    raise EArgumentException.Create('Invalid system state: ' + ErrorText);

  Count := AState.BodyCount;
  HalfStep := ATimeStepDays * 0.5;
  NewTime := AState.TimeDays + ATimeStepDays;
  if not IsFiniteValue(HalfStep) or not IsFiniteValue(NewTime) then
    raise EArgumentOutOfRangeException.Create('Time step produces a non-finite value.');

  TDirectGravity.CalculateAccelerations(AState, FirstAcceleration);
  SetLength(HalfVelocity, Count);
  SetLength(NewPosition, Count);
  SetLength(NewVelocity, Count);

  // First kick and drift.
  for I := 0 to Count - 1 do
  begin
    HalfVelocity[I].X := AState.VelocityXAUPerDay[I] +
      FirstAcceleration[I].X * HalfStep;
    HalfVelocity[I].Y := AState.VelocityYAUPerDay[I] +
      FirstAcceleration[I].Y * HalfStep;
    HalfVelocity[I].Z := AState.VelocityZAUPerDay[I] +
      FirstAcceleration[I].Z * HalfStep;

    NewPosition[I].X := AState.PositionXAU[I] +
      HalfVelocity[I].X * ATimeStepDays;
    NewPosition[I].Y := AState.PositionYAU[I] +
      HalfVelocity[I].Y * ATimeStepDays;
    NewPosition[I].Z := AState.PositionZAU[I] +
      HalfVelocity[I].Z * ATimeStepDays;

    if not IsFiniteValue(HalfVelocity[I].X) or
       not IsFiniteValue(HalfVelocity[I].Y) or
       not IsFiniteValue(HalfVelocity[I].Z) or
       not IsFiniteValue(NewPosition[I].X) or
       not IsFiniteValue(NewPosition[I].Y) or
       not IsFiniteValue(NewPosition[I].Z) then
      raise EArgumentException.CreateFmt(
        'Integration produced a non-finite intermediate value for body %d.', [I]);
  end;

  // Evaluate the second kick on a private state.
  TempState := TSystemState.Create;
  try
    TempState.SetBodyCount(Count);
    TempState.TimeDays := NewTime;

    for I := 0 to Count - 1 do
    begin
      TempState.BodyInfo[I] := AState.BodyInfo[I];
      TempState.MassSolar[I] := AState.MassSolar[I];
      TempState.RadiusAU[I] := AState.RadiusAU[I];
      TempState.PositionXAU[I] := NewPosition[I].X;
      TempState.PositionYAU[I] := NewPosition[I].Y;
      TempState.PositionZAU[I] := NewPosition[I].Z;
      TempState.VelocityXAUPerDay[I] := HalfVelocity[I].X;
      TempState.VelocityYAUPerDay[I] := HalfVelocity[I].Y;
      TempState.VelocityZAUPerDay[I] := HalfVelocity[I].Z;
    end;

    TDirectGravity.CalculateAccelerations(TempState, SecondAcceleration);
  finally
    TempState.Free;
  end;

  // Complete the second kick and validate before committing the new state.
  for I := 0 to Count - 1 do
  begin
    NewVelocity[I].X := HalfVelocity[I].X +
      SecondAcceleration[I].X * HalfStep;
    NewVelocity[I].Y := HalfVelocity[I].Y +
      SecondAcceleration[I].Y * HalfStep;
    NewVelocity[I].Z := HalfVelocity[I].Z +
      SecondAcceleration[I].Z * HalfStep;

    if not IsFiniteValue(NewVelocity[I].X) or
       not IsFiniteValue(NewVelocity[I].Y) or
       not IsFiniteValue(NewVelocity[I].Z) then
      raise EArgumentException.CreateFmt(
        'Integration produced a non-finite velocity for body %d.', [I]);
  end;

  for I := 0 to Count - 1 do
  begin
    AState.PositionXAU[I] := NewPosition[I].X;
    AState.PositionYAU[I] := NewPosition[I].Y;
    AState.PositionZAU[I] := NewPosition[I].Z;
    AState.VelocityXAUPerDay[I] := NewVelocity[I].X;
    AState.VelocityYAUPerDay[I] := NewVelocity[I].Y;
    AState.VelocityZAUPerDay[I] := NewVelocity[I].Z;
  end;
  AState.TimeDays := NewTime;
end;

end.
