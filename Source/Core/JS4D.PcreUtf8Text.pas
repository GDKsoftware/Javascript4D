unit JS4D.PcreUtf8Text;

{$SCOPEDENUMS ON}

interface

uses
  System.SysUtils;

type
  TJSUtf8Encoding = (CodeUnits, CodePoints);

  TJSPcreUtf8Text = record
  private
    const
      ONE_BYTE_LIMIT = $80;
      TWO_BYTE_LIMIT = $800;
      MAX_BYTES_PER_UNIT = 3;
      TERMINATOR_LENGTH = 1;
      CONTINUATION_MARKER = $80;
      CONTINUATION_PAYLOAD_MASK = $3F;
      CONTINUATION_PAYLOAD_BITS = 6;
      TWO_BYTE_MARKER = $C0;
      THREE_BYTE_MARKER = $E0;
      FOUR_BYTE_MARKER = $F0;
      HEX_DIGITS_PER_UNIT = 4;

    var
      FBytes: TBytes;
      FByteLength: Integer;
      FUnitOffsets: TArray<Integer>;

    class function ReplaceSurrogateEscapes(const Pattern: string): string; static;
    class function TryReadSurrogateEscape(const Pattern: string; const Index: Integer;
                                          out CodeUnit: Char): Boolean; static;

    procedure AppendUnits(const Text: string; const Encoding: TJSUtf8Encoding);
    procedure AppendCodePoint(const CodePoint: Integer);
    procedure AppendByte(const Value: Integer);

  public
    class function Encode(const Text: string; const Encoding: TJSUtf8Encoding): TJSPcreUtf8Text; static;
    class function EncodePattern(const Pattern: string; const Encoding: TJSUtf8Encoding): TJSPcreUtf8Text; static;

    function IsEncoded: Boolean;
    function Data: MarshaledAString;
    function ByteOffsetOf(const UnitIndex: Integer): Integer;
    function UnitIndexOf(const ByteOffset: Integer): Integer;

    property ByteLength: Integer read FByteLength;
  end;

implementation

uses
  System.Math,
  JS4D.AsciiDigits,
  JS4D.RegExpCharacters,
  JS4D.Utf16;

{ TJSPcreUtf8Text }

class function TJSPcreUtf8Text.Encode(const Text: string; const Encoding: TJSUtf8Encoding): TJSPcreUtf8Text;
begin
  Result := Default(TJSPcreUtf8Text);
  SetLength(Result.FBytes, Length(Text) * MAX_BYTES_PER_UNIT + TERMINATOR_LENGTH);
  SetLength(Result.FUnitOffsets, Length(Text) + 1);

  Result.AppendUnits(Text, Encoding);
  Result.FUnitOffsets[Length(Text)] := Result.FByteLength;
  Result.FBytes[Result.FByteLength] := 0;
end;

class function TJSPcreUtf8Text.EncodePattern(const Pattern: string; const Encoding: TJSUtf8Encoding): TJSPcreUtf8Text;
begin
  const Literal = ReplaceSurrogateEscapes(Pattern);

  Result := Encode(Literal, Encoding);
end;

class function TJSPcreUtf8Text.ReplaceSurrogateEscapes(const Pattern: string): string;
begin
  const Replaced = TStringBuilder.Create(Length(Pattern));
  try
    var Index := 1;
    while Index <= Length(Pattern) do
    begin
      var CodeUnit: Char;
      const IsEscape = (Pattern[Index] = BACKSLASH);
      if not IsEscape then
      begin
        Replaced.Append(Pattern[Index]);
        Inc(Index);
      end
      else if TryReadSurrogateEscape(Pattern, Index, CodeUnit) then
      begin
        Replaced.Append(CodeUnit);
        Inc(Index, ESCAPE_LENGTH + HEX_DIGITS_PER_UNIT);
      end
      else
      begin
        const EscapeLength = Min(ESCAPE_LENGTH, Length(Pattern) - Index + 1);
        Replaced.Append(Pattern, Index - 1, EscapeLength);
        Inc(Index, EscapeLength);
      end;
    end;

    Result := Replaced.ToString;
  finally
    Replaced.Free;
  end;
end;

class function TJSPcreUtf8Text.TryReadSurrogateEscape(const Pattern: string; const Index: Integer;
                                                      out CodeUnit: Char): Boolean;
begin
  CodeUnit := #0;

  const IsUnicodeEscape = ((Index < Length(Pattern)) and (Pattern[Index + 1] = UNICODE_ESCAPE_MARK));
  if not IsUnicodeEscape then
    Exit(False);

  var Value: Integer;
  const HasUnitDigits = TJSAsciiDigits.TryParseHex(Pattern, Index + ESCAPE_LENGTH, HEX_DIGITS_PER_UNIT, Value);
  const IsSurrogate = (HasUnitDigits and (Value >= HIGH_SURROGATE_FIRST) and (Value <= LOW_SURROGATE_LAST));
  if IsSurrogate then
    CodeUnit := Char(Value);

  Result := IsSurrogate;
end;

procedure TJSPcreUtf8Text.AppendUnits(const Text: string; const Encoding: TJSUtf8Encoding);
begin
  var Index := 1;
  while Index <= Length(Text) do
  begin
    FUnitOffsets[Index - 1] := FByteLength;

    const IsPair = ((Encoding = TJSUtf8Encoding.CodePoints) and TJSUtf16.IsPairAt(Text, Index));
    if IsPair then
    begin
      var Width: Integer;
      const CodePoint = TJSUtf16.CodePointAt(Text, Index, Width);
      FUnitOffsets[Index] := FByteLength;
      AppendCodePoint(CodePoint);
      Inc(Index, Width);
    end
    else
    begin
      AppendCodePoint(Ord(Text[Index]));
      Inc(Index);
    end;
  end;
end;

procedure TJSPcreUtf8Text.AppendCodePoint(const CodePoint: Integer);
begin
  const IsOneByte = (CodePoint < ONE_BYTE_LIMIT);
  const IsTwoBytes = (CodePoint < TWO_BYTE_LIMIT);
  const IsThreeBytes = (CodePoint < FIRST_SUPPLEMENTARY_CODE_POINT);

  if IsOneByte then
  begin
    AppendByte(CodePoint);
  end
  else if IsTwoBytes then
  begin
    AppendByte(TWO_BYTE_MARKER or (CodePoint shr CONTINUATION_PAYLOAD_BITS));
    AppendByte(CONTINUATION_MARKER or (CodePoint and CONTINUATION_PAYLOAD_MASK));
  end
  else if IsThreeBytes then
  begin
    AppendByte(THREE_BYTE_MARKER or (CodePoint shr (2 * CONTINUATION_PAYLOAD_BITS)));
    AppendByte(CONTINUATION_MARKER or ((CodePoint shr CONTINUATION_PAYLOAD_BITS) and CONTINUATION_PAYLOAD_MASK));
    AppendByte(CONTINUATION_MARKER or (CodePoint and CONTINUATION_PAYLOAD_MASK));
  end
  else
  begin
    AppendByte(FOUR_BYTE_MARKER or (CodePoint shr (3 * CONTINUATION_PAYLOAD_BITS)));
    AppendByte(CONTINUATION_MARKER or ((CodePoint shr (2 * CONTINUATION_PAYLOAD_BITS)) and CONTINUATION_PAYLOAD_MASK));
    AppendByte(CONTINUATION_MARKER or ((CodePoint shr CONTINUATION_PAYLOAD_BITS) and CONTINUATION_PAYLOAD_MASK));
    AppendByte(CONTINUATION_MARKER or (CodePoint and CONTINUATION_PAYLOAD_MASK));
  end;
end;

procedure TJSPcreUtf8Text.AppendByte(const Value: Integer);
begin
  FBytes[FByteLength] := Byte(Value);
  Inc(FByteLength);
end;

function TJSPcreUtf8Text.IsEncoded: Boolean;
begin
  Result := Assigned(FBytes);
end;

function TJSPcreUtf8Text.Data: MarshaledAString;
begin
  Result := MarshaledAString(@FBytes[0]);
end;

function TJSPcreUtf8Text.ByteOffsetOf(const UnitIndex: Integer): Integer;
begin
  const IsBeforeTheText = (UnitIndex < 0);
  if IsBeforeTheText then
    Exit(UnitIndex);

  const UnitCount = High(FUnitOffsets);
  const IsPastTheEnd = (UnitIndex > UnitCount);
  if IsPastTheEnd then
    Exit(FByteLength + UnitIndex - UnitCount);

  Result := FUnitOffsets[UnitIndex];
end;

function TJSPcreUtf8Text.UnitIndexOf(const ByteOffset: Integer): Integer;
begin
  var First := 0;
  var Last := High(FUnitOffsets);
  while First < Last do
  begin
    const Middle = (First + Last) div 2;
    const IsBeforeOffset = (FUnitOffsets[Middle] < ByteOffset);
    if IsBeforeOffset then
    begin
      First := Middle + 1;
    end
    else
    begin
      Last := Middle;
    end;
  end;

  Result := First;
end;

end.
