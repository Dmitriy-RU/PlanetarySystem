unit PlanetarySystem.Core.NumericFormat;

interface

uses
  System.SysUtils;

function DoubleToStringRoundTrip(const AValue: Double;
  const AFormatSettings: TFormatSettings): string;

implementation

function DoubleToStringRoundTrip(const AValue: Double;
  const AFormatSettings: TFormatSettings): string;
begin
  Result := FloatToStrF(AValue, ffGeneral, 17, 0, AFormatSettings);
end;

end.
