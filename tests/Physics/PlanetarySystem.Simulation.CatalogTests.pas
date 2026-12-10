unit PlanetarySystem.Simulation.CatalogTests;

interface

procedure RunBodyCatalogTests;

implementation

uses
  System.SysUtils,
  System.Types,
  System.Classes,
  PlanetarySystem.Core.Types,
  PlanetarySystem.Simulation.Catalog;

procedure RunBodyCatalogTests;
var
  Entries: TArray<TBodyCatalogEntry>;
  Names: TStringList;
  I, J: Integer;
  HasSun: Boolean;
  StarCount, SolarSystemCount: Integer;
  ParentFound: Boolean;
begin
  Entries := TBodyCatalog.GetEntries;
  if Length(Entries) <> 115 then
    raise Exception.CreateFmt(
      'The built-in catalog must contain exactly 115 entries; found %d.',
      [Length(Entries)]);

  Names := TStringList.Create;
  try
    Names.CaseSensitive := False;
    Names.Sorted := True;
    Names.Duplicates := dupError;
    HasSun := False;
    StarCount := 0;
    SolarSystemCount := 0;

    for I := 0 to High(Entries) do
    begin
      if Trim(Entries[I].Name) = '' then
        raise Exception.CreateFmt('Catalog entry %d has no name.', [I]);
      if Entries[I].MassSolar <= 0.0 then
        raise Exception.CreateFmt('Catalog entry "%s" has invalid mass.',
          [Entries[I].Name]);
      if Entries[I].RadiusKm <= 0.0 then
        raise Exception.CreateFmt('Catalog entry "%s" has invalid radius.',
          [Entries[I].Name]);
      if Trim(Entries[I].Source) = '' then
        raise Exception.CreateFmt('Catalog entry "%s" has no source note.',
          [Entries[I].Name]);

      if Entries[I].HasOrbit then
      begin
        if Entries[I].SemiMajorAxisAU <= 0.0 then
          raise Exception.CreateFmt('Catalog entry "%s" has invalid orbit size.',
            [Entries[I].Name]);
        if (Entries[I].Eccentricity < 0.0) or
           (Entries[I].Eccentricity >= 1.0) then
          raise Exception.CreateFmt('Catalog entry "%s" has unsupported eccentricity.',
            [Entries[I].Name]);
      end;

      Names.Add(Entries[I].Name);
      if Entries[I].Category = bccStar then
        Inc(StarCount)
      else
        Inc(SolarSystemCount);
      if SameText(Entries[I].Name, 'Sun') and
         (Entries[I].Kind = bkStar) then
        HasSun := True;

      if Entries[I].Kind = bkNaturalSatellite then
      begin
        ParentFound := False;
        for J := 0 to High(Entries) do
          if SameText(Entries[J].Name, Entries[I].ParentName) and
             (Entries[J].Kind = bkPlanet) then
          begin
            ParentFound := True;
            Break;
          end;
        if not ParentFound then
          raise Exception.CreateFmt(
            'Catalog satellite "%s" has no supported parent planet "%s".',
            [Entries[I].Name, Entries[I].ParentName]);
      end;
    end;

    if not HasSun then
      raise Exception.Create('The catalog does not contain the Sun.');
    if StarCount <> 15 then
      raise Exception.CreateFmt('Expected 15 stars, found %d.', [StarCount]);
    if SolarSystemCount <> 100 then
      raise Exception.CreateFmt('Expected 100 Solar System objects, found %d.',
        [SolarSystemCount]);
  finally
    Names.Free;
  end;
end;

end.
