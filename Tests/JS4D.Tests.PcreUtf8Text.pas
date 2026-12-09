unit JS4D.Tests.PcreUtf8Text;

{$SCOPEDENUMS ON}

interface

uses
  DUnitX.TestFramework,
  JS4D.PcreUtf8Text;

type
  [TestFixture]
  TPcreUtf8TextTests = class
  private
    class function HexBytes(const Text: TJSPcreUtf8Text): string; static;
    class function ByteOffsets(const Text: TJSPcreUtf8Text; const UnitCount: Integer): string; static;
    class function UnitIndexes(const Text: TJSPcreUtf8Text; const Offsets: array of Integer): string; static;
    class function TerminatorOf(const Text: TJSPcreUtf8Text): Byte; static;

  public
    [Test]
    [TestCase('ASCII', 'ab,CodeUnits,6162')]
    [TestCase('Two-byte character', #$00E9 + ',CodeUnits,C3A9')]
    [TestCase('Three-byte character', #$4E2D + ',CodeUnits,E4B8AD')]
    [TestCase('Pair as one code point', #$D83D#$DE00 + ',CodePoints,F09F9880')]
    [TestCase('Pair as two code units', #$D83D#$DE00 + ',CodeUnits,EDA0BDEDB880')]
    procedure Encode_Text_WritesUtf8Bytes(const Text: string; const Encoding: TJSUtf8Encoding; const Expected: string);

    [Test]
    procedure Encode_LoneSurrogate_UsesThreeBytes;

    [Test]
    procedure Encode_MixedText_MapsEveryCodeUnitToItsByteOffset;

    [Test]
    procedure Encode_PairAsCodePoints_MapsBothHalvesToTheStartOfTheCharacter;

    [Test]
    procedure Encode_PairAsCodeUnits_MapsEachHalfToItsOwnCharacter;

    [Test]
    procedure Encode_Text_EndsWithATerminator;

    [Test]
    procedure ByteOffsetOf_PastTheEnd_StaysPastTheEnd;

    [Test]
    [TestCase('Surrogate escape', 'a\ud83d#61EDA0BD', '#')]
    [TestCase('Escaped backslash before u', '\\ud83d#5C5C7564383364', '#')]
    [TestCase('Escape of a character that is not a surrogate', '\u0041#5C7530303431', '#')]
    [TestCase('Trailing backslash', 'A\#415C', '#')]
    procedure EncodePattern_Escapes_ReplacesOnlySurrogateEscapes(const Pattern: string; const Expected: string);
  end;

implementation

uses
  System.SysUtils;

const
  PAIR = #$D83D#$DE00;
  LONE_HIGH_SURROGATE = #$D800;
  TWO_BYTE_CHARACTER = #$00E9;
  THREE_BYTE_CHARACTER = #$4E2D;
  HEX_BYTE_FORMAT = '%.2X';
  LIST_SEPARATOR = ',';

class function TPcreUtf8TextTests.HexBytes(const Text: TJSPcreUtf8Text): string;
begin
  const Bytes = PByte(Text.Data);
  const Hex = TStringBuilder.Create;
  try
    for var Index := 0 to Text.ByteLength - 1 do
    begin
      Hex.AppendFormat(HEX_BYTE_FORMAT, [Bytes[Index]]);
    end;

    Result := Hex.ToString;
  finally
    Hex.Free;
  end;
end;

class function TPcreUtf8TextTests.ByteOffsets(const Text: TJSPcreUtf8Text; const UnitCount: Integer): string;
begin
  var Offsets: TArray<string>;
  SetLength(Offsets, UnitCount + 1);
  for var UnitIndex := 0 to UnitCount do
  begin
    const Offset = Text.ByteOffsetOf(UnitIndex);
    Offsets[UnitIndex] := IntToStr(Offset);
  end;

  Result := string.Join(LIST_SEPARATOR, Offsets);
end;

class function TPcreUtf8TextTests.UnitIndexes(const Text: TJSPcreUtf8Text; const Offsets: array of Integer): string;
begin
  var Indexes: TArray<string>;
  SetLength(Indexes, Length(Offsets));
  for var Position := 0 to High(Offsets) do
  begin
    const UnitIndex = Text.UnitIndexOf(Offsets[Position]);
    Indexes[Position] := IntToStr(UnitIndex);
  end;

  Result := string.Join(LIST_SEPARATOR, Indexes);
end;

class function TPcreUtf8TextTests.TerminatorOf(const Text: TJSPcreUtf8Text): Byte;
begin
  const Bytes = PByte(Text.Data);

  Result := Bytes[Text.ByteLength];
end;

procedure TPcreUtf8TextTests.Encode_Text_WritesUtf8Bytes(const Text: string; const Encoding: TJSUtf8Encoding;
                                                         const Expected: string);
begin
  const Encoded = TJSPcreUtf8Text.Encode(Text, Encoding);

  const Actual = HexBytes(Encoded);

  Assert.AreEqual(Expected, Actual);
end;

procedure TPcreUtf8TextTests.Encode_LoneSurrogate_UsesThreeBytes;
begin
  const Encoded = TJSPcreUtf8Text.Encode(LONE_HIGH_SURROGATE, TJSUtf8Encoding.CodePoints);

  const Actual = HexBytes(Encoded);

  Assert.AreEqual('EDA080', Actual);
end;

procedure TPcreUtf8TextTests.Encode_MixedText_MapsEveryCodeUnitToItsByteOffset;
begin
  const Encoded = TJSPcreUtf8Text.Encode('a' + TWO_BYTE_CHARACTER + THREE_BYTE_CHARACTER, TJSUtf8Encoding.CodeUnits);

  const Offsets = ByteOffsets(Encoded, 3);
  const Indexes = UnitIndexes(Encoded, [0, 1, 3, 6]);

  Assert.AreEqual('0,1,3,6', Offsets);
  Assert.AreEqual('0,1,2,3', Indexes);
end;

procedure TPcreUtf8TextTests.Encode_PairAsCodePoints_MapsBothHalvesToTheStartOfTheCharacter;
begin
  const Encoded = TJSPcreUtf8Text.Encode(PAIR + 'b', TJSUtf8Encoding.CodePoints);

  const Offsets = ByteOffsets(Encoded, 3);
  const Indexes = UnitIndexes(Encoded, [0, 4, 5]);

  Assert.AreEqual('0,0,4,5', Offsets);
  Assert.AreEqual('0,2,3', Indexes);
end;

procedure TPcreUtf8TextTests.Encode_PairAsCodeUnits_MapsEachHalfToItsOwnCharacter;
begin
  const Encoded = TJSPcreUtf8Text.Encode(PAIR + 'b', TJSUtf8Encoding.CodeUnits);

  const Offsets = ByteOffsets(Encoded, 3);
  const Indexes = UnitIndexes(Encoded, [0, 3, 6, 7]);

  Assert.AreEqual('0,3,6,7', Offsets);
  Assert.AreEqual('0,1,2,3', Indexes);
end;

procedure TPcreUtf8TextTests.Encode_Text_EndsWithATerminator;
begin
  const Encoded = TJSPcreUtf8Text.Encode(TWO_BYTE_CHARACTER, TJSUtf8Encoding.CodeUnits);

  const Terminator = TerminatorOf(Encoded);

  Assert.AreEqual(0, Integer(Terminator));
end;

procedure TPcreUtf8TextTests.ByteOffsetOf_PastTheEnd_StaysPastTheEnd;
begin
  const Encoded = TJSPcreUtf8Text.Encode(TWO_BYTE_CHARACTER, TJSUtf8Encoding.CodeUnits);

  const Offset = Encoded.ByteOffsetOf(2);

  Assert.AreEqual(3, Offset);
end;

procedure TPcreUtf8TextTests.EncodePattern_Escapes_ReplacesOnlySurrogateEscapes(const Pattern: string;
                                                                               const Expected: string);
begin
  const Encoded = TJSPcreUtf8Text.EncodePattern(Pattern, TJSUtf8Encoding.CodeUnits);

  const Actual = HexBytes(Encoded);

  Assert.AreEqual(Expected, Actual);
end;

end.
