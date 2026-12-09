unit JS4D.UnicodeNormalization;

{$SCOPEDENUMS ON}

interface

{$IFDEF MSWINDOWS}
uses
  Winapi.Windows;
{$ENDIF}

type
  TJSNormalizationForm = (NFC, NFD, NFKC, NFKD);

  TJSUnicodeNormalization = class
  private
    {$IFDEF POSIX}
    type
      TIcuErrorCode = Int32;
      TIcuNormalizerGetter = function(var ErrorCode: TIcuErrorCode): Pointer; cdecl;
      TIcuNormalize = function(const Normalizer: Pointer; const Source: PChar; const SourceLength: Int32;
                               const Target: PChar; const Capacity: Int32;
                               var ErrorCode: TIcuErrorCode): Int32; cdecl;

    const
      ICU_SUCCESS = 0;
      ICU_BUFFER_OVERFLOW = 15;
      ICU_NORMALIZE_NAME = 'unorm2_normalize';
      ICU_GETTER_NAMES: array[TJSNormalizationForm] of string = (
        'unorm2_getNFCInstance',
        'unorm2_getNFDInstance',
        'unorm2_getNFKCInstance',
        'unorm2_getNFKDInstance'
      );
      ICU_FUNCTION_NAME_FORMAT = '%s%s';
      ICU_UNAVAILABLE_MESSAGE = 'the ICU library is not available';
      ICU_ERROR_MESSAGE = 'ICU error %d';

    class var
      FIcuNormalize: TIcuNormalize;
      FIcuNormalizerGetters: array[TJSNormalizationForm] of TIcuNormalizerGetter;

    class constructor Create;

    class function IcuFunction(const Name: string): Pointer; static;
    class function IcuNormalizer(const Form: TJSNormalizationForm): Pointer; static;
    class function IcuNormalize(const Text: string; const Normalizer: Pointer): string; static;
    class function IsIcuFailure(const ErrorCode: TIcuErrorCode): Boolean; static;
    class procedure RaiseIcuError(const ErrorCode: TIcuErrorCode); static;
    {$ENDIF}

    {$IFDEF MSWINDOWS}
    class function ToNormForm(const Form: TJSNormalizationForm): TNormForm; static;
    class function TryNormalizeInto(const Text: string; const NormForm: TNormForm; const Capacity: Integer;
                                    out Normalized: string): Boolean; static;
    {$ENDIF}
    class function IsLoneSurrogate(const Text: string; const Index: Integer): Boolean; static;
    class function NormalizeRun(const Text: string; const Form: TJSNormalizationForm): string; static;

  public
    class function TryParseForm(const Name: string; out Form: TJSNormalizationForm): Boolean; static;
    class function Normalize(const Text: string; const Form: TJSNormalizationForm): string; static;
  end;

implementation

uses
  System.SysUtils,
  System.Character,
  JS4D.Errors;

type
  TFormName = record
    Name: string;
    Form: TJSNormalizationForm;
  end;

const
  NORMALIZATION_FAILED_MESSAGE = 'The string could not be normalized: %s';
  UNSUPPORTED_FORM = 'Unsupported normalization form: %d';
  FORM_NAMES: array[0..3] of TFormName = (
    (Name: 'NFC'; Form: TJSNormalizationForm.NFC),
    (Name: 'NFD'; Form: TJSNormalizationForm.NFD),
    (Name: 'NFKC'; Form: TJSNormalizationForm.NFKC),
    (Name: 'NFKD'; Form: TJSNormalizationForm.NFKD)
  );

{$IFDEF POSIX}
class constructor TJSUnicodeNormalization.Create;
begin
  if not IsICUAvailable then
    Exit;

  FIcuNormalize := IcuFunction(ICU_NORMALIZE_NAME);
  for var Form := Low(TJSNormalizationForm) to High(TJSNormalizationForm) do
  begin
    FIcuNormalizerGetters[Form] := IcuFunction(ICU_GETTER_NAMES[Form]);
  end;
end;

class function TJSUnicodeNormalization.IcuFunction(const Name: string): Pointer;
begin
  const VersionedName = Format(ICU_FUNCTION_NAME_FORMAT, [Name, LibICUSuffix]);
  Result := GetProcAddress(HICUUC, PChar(VersionedName));
end;
{$ENDIF}

{$IFDEF MSWINDOWS}
class function TJSUnicodeNormalization.ToNormForm(const Form: TJSNormalizationForm): TNormForm;
begin
  case Form of
    TJSNormalizationForm.NFC  : Result := TNormForm.NormalizationC;
    TJSNormalizationForm.NFD  : Result := TNormForm.NormalizationD;
    TJSNormalizationForm.NFKC : Result := TNormForm.NormalizationKC;
    TJSNormalizationForm.NFKD : Result := TNormForm.NormalizationKD;
  else
    raise ENotSupportedException.CreateFmt(UNSUPPORTED_FORM, [Ord(Form)]);
  end;
end;
{$ENDIF}

class function TJSUnicodeNormalization.TryParseForm(const Name: string; out Form: TJSNormalizationForm): Boolean;
begin
  Result := False;

  for var Entry in FORM_NAMES do
  begin
    const IsMatch = (Entry.Name = Name);
    if IsMatch then
    begin
      Form := Entry.Form;
      Result := True;
      Exit;
    end;
  end;
end;

class function TJSUnicodeNormalization.IsLoneSurrogate(const Text: string; const Index: Integer): Boolean;
begin
  const Current = Text[Index];
  if not Current.IsSurrogate then
    Exit(False);

  const HasNext = (Index < Length(Text));
  const FormsPair = Current.IsHighSurrogate and HasNext and Text[Index + 1].IsLowSurrogate;
  const IsSecondOfPair = Current.IsLowSurrogate and (Index > 1) and Text[Index - 1].IsHighSurrogate;

  Result := not (FormsPair or IsSecondOfPair);
end;

{$IFDEF MSWINDOWS}
class function TJSUnicodeNormalization.TryNormalizeInto(const Text: string; const NormForm: TNormForm;
                                                        const Capacity: Integer; out Normalized: string): Boolean;
begin
  SetLength(Normalized, Capacity);

  const Written = NormalizeString(NormForm, PChar(Text), Length(Text), PChar(Normalized), Capacity);
  Result := (Written > 0);
  if Result then
    SetLength(Normalized, Written);
end;

class function TJSUnicodeNormalization.NormalizeRun(const Text: string; const Form: TJSNormalizationForm): string;
begin
  if Text.IsEmpty then
    Exit(Text);

  const NormForm = ToNormForm(Form);

  var Capacity := NormalizeString(NormForm, PChar(Text), Length(Text), nil, 0);
  const CanNormalize = (Capacity > 0);
  while CanNormalize do
  begin
    var Normalized: string;
    if TryNormalizeInto(Text, NormForm, Capacity, Normalized) then
      Exit(Normalized);

    const IsBufferTooSmall = (GetLastError = ERROR_INSUFFICIENT_BUFFER);
    if not IsBufferTooSmall then
      Break;

    Capacity := Capacity * 2;
  end;

  const SystemMessage = SysErrorMessage(GetLastError);
  const Message = Format(NORMALIZATION_FAILED_MESSAGE, [SystemMessage]);
  raise TJSErrorFactory.RangeError(Message);
end;
{$ENDIF}

{$IFDEF POSIX}
class function TJSUnicodeNormalization.NormalizeRun(const Text: string; const Form: TJSNormalizationForm): string;
begin
  if Text.IsEmpty then
    Exit(Text);

  const Normalizer = IcuNormalizer(Form);
  Result := IcuNormalize(Text, Normalizer);
end;

class function TJSUnicodeNormalization.IcuNormalizer(const Form: TJSNormalizationForm): Pointer;
begin
  const IsIcuLoaded = (Assigned(FIcuNormalize) and Assigned(FIcuNormalizerGetters[Form]));
  if not IsIcuLoaded then
  begin
    const Message = Format(NORMALIZATION_FAILED_MESSAGE, [ICU_UNAVAILABLE_MESSAGE]);
    raise TJSErrorFactory.RangeError(Message);
  end;

  var ErrorCode: TIcuErrorCode := ICU_SUCCESS;
  Result := FIcuNormalizerGetters[Form](ErrorCode);
  if IsIcuFailure(ErrorCode) then
    RaiseIcuError(ErrorCode);
end;

class function TJSUnicodeNormalization.IcuNormalize(const Text: string; const Normalizer: Pointer): string;
begin
  var ErrorCode: TIcuErrorCode := ICU_SUCCESS;
  const Capacity = FIcuNormalize(Normalizer, PChar(Text), Length(Text), nil, 0, ErrorCode);

  const IsPreflightFailure = (IsIcuFailure(ErrorCode) and (ErrorCode <> ICU_BUFFER_OVERFLOW));
  if IsPreflightFailure then
    RaiseIcuError(ErrorCode);

  SetLength(Result, Capacity);
  ErrorCode := ICU_SUCCESS;
  const Written = FIcuNormalize(Normalizer, PChar(Text), Length(Text), PChar(Result), Capacity, ErrorCode);
  if IsIcuFailure(ErrorCode) then
    RaiseIcuError(ErrorCode);

  SetLength(Result, Written);
end;

class function TJSUnicodeNormalization.IsIcuFailure(const ErrorCode: TIcuErrorCode): Boolean;
begin
  Result := (ErrorCode > ICU_SUCCESS);
end;

class procedure TJSUnicodeNormalization.RaiseIcuError(const ErrorCode: TIcuErrorCode);
begin
  const IcuMessage = Format(ICU_ERROR_MESSAGE, [ErrorCode]);
  const Message = Format(NORMALIZATION_FAILED_MESSAGE, [IcuMessage]);
  raise TJSErrorFactory.RangeError(Message);
end;
{$ENDIF}

class function TJSUnicodeNormalization.Normalize(const Text: string; const Form: TJSNormalizationForm): string;
begin
  const Builder = TStringBuilder.Create;
  try
    var RunStart := 1;
    for var Index := 1 to Length(Text) do
    begin
      if not IsLoneSurrogate(Text, Index) then
        Continue;

      const Run = Copy(Text, RunStart, Index - RunStart);
      const NormalizedRun = NormalizeRun(Run, Form);
      Builder.Append(NormalizedRun);
      Builder.Append(Text[Index]);
      RunStart := Index + 1;
    end;

    const LastRun = Copy(Text, RunStart, MaxInt);
    const NormalizedLastRun = NormalizeRun(LastRun, Form);
    Builder.Append(NormalizedLastRun);
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

end.
