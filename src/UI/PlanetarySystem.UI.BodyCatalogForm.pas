unit PlanetarySystem.UI.BodyCatalogForm;

interface

uses
  System.Classes,
  System.Types,
  Vcl.Forms,
  Vcl.Controls,
  Vcl.StdCtrls,
  Vcl.ComCtrls,
  PlanetarySystem.Simulation.Catalog,
  PlanetarySystem.UI.WindowPlacement;

type
  TCatalogEntryChosenEvent = procedure(Sender: TObject;
    const AEntry: TBodyCatalogEntry) of object;

  TBodyCatalogForm = class(TForm)
  private
    FEntries: TArray<TBodyCatalogEntry>;
    FSearchEdit: TEdit;
    FCategoryCombo: TComboBox;
    FListView: TListView;
    FAddButton: TButton;
    FCloseButton: TButton;
    FOnEntryChosen: TCatalogEntryChosenEvent;
    procedure FilterChanged(Sender: TObject);
    procedure AddSelected(Sender: TObject);
    procedure CloseCatalog(Sender: TObject);
    procedure ListDblClick(Sender: TObject);
    procedure FormCloseHandler(Sender: TObject; var Action: TCloseAction);
    procedure PopulateList;
    function SelectedEntry(out AEntry: TBodyCatalogEntry): Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    property OnEntryChosen: TCatalogEntryChosenEvent
      read FOnEntryChosen write FOnEntryChosen;
  end;

implementation

uses
PlanetarySystem.Core.Types,
  System.SysUtils;

constructor TBodyCatalogForm.Create(AOwner: TComponent);
var
  LabelControl: TLabel;
begin
  inherited CreateNew(AOwner);
  Caption := 'Celestial body catalog';
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  ClientWidth := 820;
  ClientHeight := 520;
  Constraints.MinWidth := 650;
  Constraints.MinHeight := 360;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  OnClose := FormCloseHandler;
  RestoreWindowPlacement(Self, 'BodyCatalog', 820, 520);

  LabelControl := TLabel.Create(Self);
  LabelControl.Parent := Self;
  LabelControl.Caption := 'Search';
  LabelControl.SetBounds(12, 14, 55, 20);

  FSearchEdit := TEdit.Create(Self);
  FSearchEdit.Parent := Self;
  FSearchEdit.SetBounds(70, 10, 270, 26);
  FSearchEdit.TextHint := 'Name or parent body';
  FSearchEdit.OnChange := FilterChanged;

  LabelControl := TLabel.Create(Self);
  LabelControl.Parent := Self;
  LabelControl.Caption := 'Category';
  LabelControl.SetBounds(360, 14, 60, 20);

  FCategoryCombo := TComboBox.Create(Self);
  FCategoryCombo.Parent := Self;
  FCategoryCombo.SetBounds(425, 10, 190, 26);
  FCategoryCombo.Style := csDropDownList;
  FCategoryCombo.Items.Add('All categories');
  FCategoryCombo.Items.Add('Stars');
  FCategoryCombo.Items.Add('Planets');
  FCategoryCombo.Items.Add('Dwarf planets');
  FCategoryCombo.Items.Add('Natural satellites');
  FCategoryCombo.Items.Add('Small bodies');
  FCategoryCombo.ItemIndex := 0;
  FCategoryCombo.OnChange := FilterChanged;

  FListView := TListView.Create(Self);
  FListView.Parent := Self;
  FListView.SetBounds(12, 48, 796, 410);
  FListView.Anchors := [akLeft, akTop, akRight, akBottom];
  FListView.ViewStyle := vsReport;
  FListView.ReadOnly := True;
  FListView.RowSelect := True;
  FListView.HideSelection := False;
  FListView.Columns.Add.Caption := 'Name';
  FListView.Columns[0].Width := 180;
  FListView.Columns.Add.Caption := 'Category';
  FListView.Columns[1].Width := 125;
  FListView.Columns.Add.Caption := 'Parent';
  FListView.Columns[2].Width := 115;
  FListView.Columns.Add.Caption := 'Mass (solar)';
  FListView.Columns[3].Width := 115;
  FListView.Columns.Add.Caption := 'Radius (km)';
  FListView.Columns[4].Width := 100;
  FListView.Columns.Add.Caption := 'Orbit distance';
  FListView.Columns[5].Width := 130;
  FListView.OnDblClick := ListDblClick;

  FAddButton := TButton.Create(Self);
  FAddButton.Parent := Self;
  FAddButton.SetBounds(628, 472, 88, 30);
  FAddButton.Anchors := [akRight, akBottom];
  FAddButton.Caption := 'Add';
  FAddButton.Default := True;
  FAddButton.OnClick := AddSelected;

  FCloseButton := TButton.Create(Self);
  FCloseButton.Parent := Self;
  FCloseButton.SetBounds(720, 472, 88, 30);
  FCloseButton.Anchors := [akRight, akBottom];
  FCloseButton.Caption := 'Close';
  FCloseButton.Cancel := True;
  FCloseButton.OnClick := CloseCatalog;

  FEntries := TBodyCatalog.GetEntries;
  PopulateList;
end;

procedure TBodyCatalogForm.FormCloseHandler(Sender: TObject;
  var Action: TCloseAction);
begin
  SaveWindowPlacement(Self, 'BodyCatalog');
  Action := caHide;
end;

procedure TBodyCatalogForm.FilterChanged(Sender: TObject);
begin
  PopulateList;
end;

procedure TBodyCatalogForm.PopulateList;
var
  Entry: TBodyCatalogEntry;
  Item: TListItem;
  I, CategoryIndex: Integer;
  SearchText, OrbitText: string;
begin
  SearchText := UpperCase(Trim(FSearchEdit.Text));
  CategoryIndex := FCategoryCombo.ItemIndex;
  FListView.Items.BeginUpdate;
  try
    FListView.Items.Clear;
    for I := 0 to High(FEntries) do
    begin
      Entry := FEntries[I];
      if (CategoryIndex > 0) and
         (Ord(Entry.Category) <> CategoryIndex - 1) then
        Continue;
      if (SearchText <> '') and
         (Pos(SearchText, UpperCase(Entry.Name)) = 0) and
         (Pos(SearchText, UpperCase(Entry.ParentName)) = 0) then
        Continue;

      Item := FListView.Items.Add;
      Item.Caption := Entry.Name;
      Item.SubItems.Add(TBodyCatalog.CategoryName(Entry.Category));
      Item.SubItems.Add(Entry.ParentName);
      Item.SubItems.Add(FloatToStrF(Entry.MassSolar, ffGeneral, 7, 0,
        TFormatSettings.Invariant));
      Item.SubItems.Add(FloatToStrF(Entry.RadiusKm, ffGeneral, 7, 0,
        TFormatSettings.Invariant));
      if Entry.HasOrbit then
      begin
        if Entry.Kind = bkNaturalSatellite then
          OrbitText := FloatToStrF(Entry.SemiMajorAxisAU * 149.5978707,
            ffGeneral, 7, 0, TFormatSettings.Invariant) + ' million km'
        else
          OrbitText := FloatToStrF(Entry.SemiMajorAxisAU, ffGeneral, 7, 0,
            TFormatSettings.Invariant) + ' AU';
      end
      else
        OrbitText := '';
      Item.SubItems.Add(OrbitText);
      Item.Data := Pointer(NativeInt(I + 1));
    end;
  finally
    FListView.Items.EndUpdate;
  end;
end;

function TBodyCatalogForm.SelectedEntry(
  out AEntry: TBodyCatalogEntry): Boolean;
var
  Index: NativeInt;
begin
  Result := False;
  if (FListView.Selected = nil) or (FListView.Selected.Data = nil) then
    Exit;
  Index := NativeInt(FListView.Selected.Data) - 1;
  if (Index < 0) or (Index > High(FEntries)) then
    Exit;
  AEntry := FEntries[Index];
  Result := True;
end;

procedure TBodyCatalogForm.AddSelected(Sender: TObject);
var
  Entry: TBodyCatalogEntry;
begin
  if not SelectedEntry(Entry) then
    Exit;
  if Assigned(FOnEntryChosen) then
  begin
    FOnEntryChosen(Self, Entry);
    SaveWindowPlacement(Self, 'BodyCatalog');
    Hide;
  end;
end;

procedure TBodyCatalogForm.ListDblClick(Sender: TObject);
begin
  AddSelected(Sender);
end;

procedure TBodyCatalogForm.CloseCatalog(Sender: TObject);
begin
  SaveWindowPlacement(Self, 'BodyCatalog');
  Hide;
end;

end.
