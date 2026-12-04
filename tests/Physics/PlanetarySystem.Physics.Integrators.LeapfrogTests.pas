unit PlanetarySystem.Physics.Integrators.LeapfrogTests;

interface

procedure RunLeapfrogTests;

implementation

uses
  System.SysUtils,
  System.Math,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Core.State,
  PlanetarySystem.Physics.Integrators.Leapfrog;

procedure CheckNear(const AActual, AExpected, ATolerance: Double;
  const AMessage: string);
begin
  if IsNan(AActual) or IsInfinite(AActual) or
     (Abs(AActual - AExpected) > ATolerance) then
    raise Exception.CreateFmt('%s Expected %.16g, got %.16g',
      [AMessage, AExpected, AActual]);
end;

procedure TestFreeDriftAndTime;
var
  State: TSystemState;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(1);
    State.PositionXAU[0] := 2.0;
    State.PositionYAU[0] := -1.0;
    State.VelocityXAUPerDay[0] := 0.25;
    State.VelocityYAUPerDay[0] := -0.5;
    TLeapfrogIntegrator.Step(State, 4.0);
    CheckNear(State.PositionXAU[0], 3.0, 1.0E-14, 'Free-drift X position is incorrect.');
    CheckNear(State.PositionYAU[0], -3.0, 1.0E-14, 'Free-drift Y position is incorrect.');
    CheckNear(State.TimeDays, 4.0, 0.0, 'Simulation time was not advanced by dt.');
  finally
    State.Free;
  end;
end;

procedure TestTwoBodyCenterOfMass;
var
  State: TSystemState;
  InitialCenterX, InitialCenterY, FinalCenterX, FinalCenterY: Double;
  I: Integer;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.001;
    State.PositionXAU[0] := -0.001;
    State.PositionXAU[1] := 0.999;
    State.VelocityYAUPerDay[0] := -0.0001;
    State.VelocityYAUPerDay[1] := 0.1;

    InitialCenterX := 0.0;
    InitialCenterY := 0.0;
    for I := 0 to 1 do
    begin
      InitialCenterX := InitialCenterX + State.MassSolar[I] * State.PositionXAU[I];
      InitialCenterY := InitialCenterY + State.MassSolar[I] * State.PositionYAU[I];
    end;

    for I := 1 to 100 do
      TLeapfrogIntegrator.Step(State, 0.1);

    FinalCenterX := 0.0;
    FinalCenterY := 0.0;
    for I := 0 to 1 do
    begin
      FinalCenterX := FinalCenterX + State.MassSolar[I] * State.PositionXAU[I];
      FinalCenterY := FinalCenterY + State.MassSolar[I] * State.PositionYAU[I];
    end;

    CheckNear(FinalCenterX, InitialCenterX, 1.0E-12, 'Two-body center of mass drifted in X.');
    CheckNear(FinalCenterY, InitialCenterY, 1.0E-12, 'Two-body center of mass drifted in Y.');
    CheckNear(State.TimeDays, 10.0, 1.0E-13, 'Repeated integration steps accumulated incorrect time.');
  finally
    State.Free;
  end;
end;

procedure TestCircularOrbitEnergyBounded;
var
  State: TSystemState;
  G, InitialEnergy, Energy, MaxRelativeError, Radius, SpeedSquared: Double;
  I: Integer;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    G := GravitationalConstantAU3PerSolarMassDay2;
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 0.0;
    State.PositionXAU[1] := 1.0;
    State.VelocityYAUPerDay[1] := Sqrt(G);
    InitialEnergy := -0.5 * G;
    MaxRelativeError := 0.0;

    for I := 1 to 5000 do
    begin
      TLeapfrogIntegrator.Step(State, 2.0);
      Radius := Sqrt(Sqr(State.PositionXAU[1]) + Sqr(State.PositionYAU[1]) +
        Sqr(State.PositionZAU[1]));
      SpeedSquared := Sqr(State.VelocityXAUPerDay[1]) +
        Sqr(State.VelocityYAUPerDay[1]) + Sqr(State.VelocityZAUPerDay[1]);
      Energy := 0.5 * SpeedSquared - G / Radius;
      MaxRelativeError := Max(MaxRelativeError,
        Abs((Energy - InitialEnergy) / InitialEnergy));
    end;

    if MaxRelativeError > 1.0E-5 then
      raise Exception.CreateFmt('Leapfrog orbital energy error exceeded limit: %.8g',
        [MaxRelativeError]);
  finally
    State.Free;
  end;
end;

procedure TestFailureDoesNotModifyState;
var
  State: TSystemState;
  Raised: Boolean;
  OldX, OldV, OldTime: Double;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(2);
    State.MassSolar[0] := 1.0;
    State.MassSolar[1] := 1.0;
    State.PositionXAU[0] := 0.0;
    State.PositionXAU[1] := 1.0;
    State.VelocityXAUPerDay[1] := -1.0E308;
    State.TimeDays := 123.0;
    OldX := State.PositionXAU[1];
    OldV := State.VelocityXAUPerDay[1];
    OldTime := State.TimeDays;
    Raised := False;

    try
      TLeapfrogIntegrator.Step(State, 10.0);
    except
      on E: EArgumentException do
        Raised := True;
    end;

    if not Raised then
      raise Exception.Create('Invalid intermediate position was not rejected.');
    CheckNear(State.PositionXAU[1], OldX, 0.0, 'State position changed after a failed step.');
    CheckNear(State.VelocityXAUPerDay[1], OldV, 0.0, 'State velocity changed after a failed step.');
    CheckNear(State.TimeDays, OldTime, 0.0, 'State time changed after a failed step.');
  finally
    State.Free;
  end;
end;

procedure TestInvalidTimeStepRejected;
var
  State: TSystemState;
  Raised: Boolean;
begin
  State := TSystemState.Create;
  try
    State.SetBodyCount(0);
    Raised := False;
    try
      TLeapfrogIntegrator.Step(State, 0.0);
    except
      on E: EArgumentOutOfRangeException do
        Raised := True;
    end;
    if not Raised then
      raise Exception.Create('Zero time step must be rejected.');
  finally
    State.Free;
  end;
end;

procedure RunLeapfrogTests;
begin
  TestFreeDriftAndTime;
  TestTwoBodyCenterOfMass;
  TestCircularOrbitEnergyBounded;
  TestFailureDoesNotModifyState;
  TestInvalidTimeStepRejected;
end;

end.
