unit JS4D.PiOverTwoReduction;

// Writes an angle as a whole number of quarter turns plus a remainder of at most pi/4, in plain double
// precision, so that every platform returns the same bits. The remainder comes as a head and a tail that
// together hold more digits than one Double.
//
// The algorithm and its tables follow e_rem_pio2.c and k_rem_pio2.c of fdlibm:
//
// ====================================================
// Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.
//
// Developed at SunSoft, a Sun Microsystems, Inc. business.
// Permission to use, copy, modify, and distribute this
// software is freely granted, provided that this notice
// is preserved.
// ====================================================
//
// A caller runs Reduce inside TJSDoublePrecision; see JS4D.StrictMath for how double precision is enforced.

{$SCOPEDENUMS ON}
{$EXCESSPRECISION OFF}

interface

uses
  JS4D.Binary64;

type
  TJSReducedAngle = record
    Quadrant: Integer;
    Head: Double;
    Tail: Double;
  end;

  // The product of an argument and 2/pi in pieces of 24 bits, for an argument too large to reduce by
  // subtracting multiples of pi/2. The pieces that only add whole turns are never computed.
  TJSTwoOverPiProduct = record
  private
    const
      LAST_ENTRY = 19;
      INITIAL_TERMS = 4;
      LAST_PI_PART = 4;
      DIGIT_BITS = 24;
      DIGIT_BASE = $1000000;
      LARGEST_DIGIT = $FFFFFF;
      TOP_DIGIT_BIT = 23;
      QUADRANT_MASK = 7;
      EXPONENT_SHIFT = 20;
      CHUNK_EXPONENT_OFFSET = 1046;
      EXPONENT_HEADROOM = 3;
      LAST_CHUNK = 2;

      ZERO: Double = 0;
      EIGHTH: Double = 0.125;
      HALF: Double = 0.5;
      ONE: Double = 1;
      EIGHT: Double = 8;

      TWO_POW24: TJSDoubleBits = (Bits: $4170000000000000);
      TWO_POW_MINUS24: TJSDoubleBits = (Bits: $3E70000000000000);

      TWO_OVER_PI: array[0..65] of Integer = (
        $A2F983, $6E4E44, $1529FC, $2757D1, $F534DD, $C0DB62,
        $95993C, $439041, $FE5163, $ABDEBB, $C561B7, $246E3A,
        $424DD2, $E00649, $2EEA09, $D1921C, $FE1DEB, $1CB129,
        $A73EE8, $8235F5, $2EBB44, $84E99C, $7026B4, $5F7E41,
        $3991D6, $398353, $39F49C, $845F8B, $BDF928, $3B1FF8,
        $97FFDE, $05980F, $EF2F11, $8B5A0A, $6D1F6D, $367ECF,
        $27CB09, $B74F46, $3F669E, $5FEA2D, $7527BA, $C7EBE5,
        $F17B3D, $0739F7, $8A5292, $EA6BFB, $5FB11F, $8D5D08,
        $560330, $46FC7B, $6BABF0, $CFBC20, $9AF436, $1DA9E3,
        $91615E, $E61B08, $659985, $5F14A0, $68408D, $FFD880,
        $4D7327, $310606, $1556CA, $73A8C9, $60E27B, $C08C6B);

      PI_OVER_TWO_PARTS: array[0..7] of TJSDoubleBits = (
        (Bits: $3FF921FB40000000), (Bits: $3E74442D00000000), (Bits: $3CF8469880000000),
        (Bits: $3B78CC5160000000), (Bits: $39F01B8380000000), (Bits: $387A252040000000),
        (Bits: $36E3822280000000), (Bits: $3569F31D00000000));

    type
      TTermValues = array[0..LAST_ENTRY] of Double;

    var
      FChunks: array[0..LAST_CHUNK] of Double;
      FLastChunk: Integer;
      FFirstDigit: Integer;
      FExponent: Integer;
      FLastTerm: Integer;
      FFactors: TTermValues;
      FTerms: TTermValues;
      FDigits: array[0..LAST_ENTRY] of Integer;
      FFraction: Double;
      FQuadrant: Integer;
      FHalfMarker: Integer;

    procedure Start(const LastChunk, Exponent: Integer);
    function TermOf(const Term: Integer): Double;
    procedure Distill;
    procedure TakeQuadrant;
    procedure Complement;
    function NeedsMoreTerms: Boolean;
    procedure AddTerms;
    procedure SplitFraction;
    function SumRemainder: TJSReducedAngle;

  public
    class function Create(const Size: Double): TJSTwoOverPiProduct; static;

    function Reduce: TJSReducedAngle;
  end;

  TJSPiOverTwoReduction = class
  private
    const
      QUARTER_PI_HIGH = $3FE921FB;
      HALF_PI_HIGH = $3FF921FB;
      THREE_QUARTER_PI_HIGH = $4002D97C;
      MEDIUM_LIMIT_HIGH = $413921FB;
      EXPONENT_SHIFT = 20;
      EXPONENT_MASK = $7FF;
      TABLED_MULTIPLES = 32;
      SECOND_PART_LOSS = 16;
      THIRD_PART_LOSS = 49;

      ZERO: Double = 0;
      HALF: Double = 0.5;

      TWO_OVER_PI: TJSDoubleBits = (Bits: $3FE45F306DC9C883);
      FIRST_PART: TJSDoubleBits = (Bits: $3FF921FB54400000);
      FIRST_REST: TJSDoubleBits = (Bits: $3DD0B4611A626331);
      SECOND_PART: TJSDoubleBits = (Bits: $3DD0B4611A600000);
      SECOND_REST: TJSDoubleBits = (Bits: $3BA3198A2E037073);
      THIRD_PART: TJSDoubleBits = (Bits: $3BA3198A2E000000);
      THIRD_REST: TJSDoubleBits = (Bits: $397B839A252049C1);

      // The high word of each multiple of pi/2 up to 32; an argument with another high word loses no digits
      // in the first subtraction.
      MULTIPLE_HIGH: array[0..TABLED_MULTIPLES - 1] of Integer = (
        $3FF921FB, $400921FB, $4012D97C, $401921FB, $401F6A7A, $4022D97C,
        $4025FDBB, $402921FB, $402C463A, $402F6A7A, $4031475C, $4032D97C,
        $40346B9C, $4035FDBB, $40378FDB, $403921FB, $403AB41B, $403C463A,
        $403DD85A, $403F6A7A, $40407E4C, $4041475C, $4042106C, $4042D97C,
        $4043A28C, $40446B9C, $404534AC, $4045FDBB, $4046C6CB, $40478FDB,
        $404858EB, $404921FB);

    type
      TPartialRemainder = record
        Rest: Double;
        Lost: Double;
        Head: Double;
      end;

    class function ReduceSize(const Size: Double; const SizeHigh: Integer): TJSReducedAngle; static;
    class function ReduceByOne(const Size: Double; const SizeHigh: Integer): TJSReducedAngle; static;
    class function ReduceMedium(const Size: Double; const SizeHigh: Integer): TJSReducedAngle; static;
    class function SubtractNextPart(const Count: Double; const Previous: TPartialRemainder;
                                    const Part, PartRest: Double): TPartialRemainder; static;
    class function LostBits(const SizeHigh: Integer; const Head: Double): Integer; static;

  public
    class function Reduce(const Value: Double): TJSReducedAngle; static;
  end;

implementation

uses
  JS4D.DoubleWords,
  System.Math;

{ TJSTwoOverPiProduct }

class function TJSTwoOverPiProduct.Create(const Size: Double): TJSTwoOverPiProduct;
begin
  const High = TJSDoubleWords.HighWord(Size);
  const Exponent = (High shr EXPONENT_SHIFT) - CHUNK_EXPONENT_OFFSET;
  const ScaledHigh = High - (Exponent shl EXPONENT_SHIFT);

  var Rest: Double := TJSDoubleWords.WithHighWord(Size, ScaledHigh);
  for var Index := 0 to LAST_CHUNK - 1 do
  begin
    const Whole: Double = TJSDoubleWords.WholePart(Rest);
    const Fraction: Double = Rest - Whole;

    Result.FChunks[Index] := Whole;
    Rest := Fraction * TWO_POW24.Value;
  end;
  Result.FChunks[LAST_CHUNK] := Rest;

  var LastChunk := LAST_CHUNK;
  while Result.FChunks[LastChunk] = ZERO do
    Dec(LastChunk);

  Result.Start(LastChunk, Exponent);
end;

function TJSTwoOverPiProduct.Reduce: TJSReducedAngle;
begin
  var IsComplete: Boolean;
  repeat
    Distill;
    TakeQuadrant;

    IsComplete := not NeedsMoreTerms;
    if not IsComplete then
      AddTerms;
  until IsComplete;

  SplitFraction;

  Result := SumRemainder;
end;

procedure TJSTwoOverPiProduct.Start(const LastChunk, Exponent: Integer);
begin
  const WholeDigits = (Exponent - EXPONENT_HEADROOM) div DIGIT_BITS;

  FLastChunk   := LastChunk;
  FFirstDigit  := Max(0, WholeDigits);
  FExponent    := Exponent - DIGIT_BITS * (FFirstDigit + 1);
  FFraction    := ZERO;
  FQuadrant    := 0;
  FHalfMarker  := 0;

  var Digit := FFirstDigit - FLastChunk;
  for var Index := 0 to FLastChunk + INITIAL_TERMS do
  begin
    const IsBeforeTable = (Digit < 0);
    if IsBeforeTable then
      FFactors[Index] := ZERO
    else
      FFactors[Index] := TWO_OVER_PI[Digit];

    Inc(Digit);
  end;

  for var Term := 0 to INITIAL_TERMS do
  begin
    FTerms[Term] := TermOf(Term);
  end;
  FLastTerm := INITIAL_TERMS;
end;

function TJSTwoOverPiProduct.TermOf(const Term: Integer): Double;
begin
  Result := ZERO;
  for var Chunk := 0 to FLastChunk do
  begin
    Result := Result + FChunks[Chunk] * FFactors[FLastChunk + Term - Chunk];
  end;
end;

// Carries the terms into digits of 24 bits, lowest term first; what is left of the highest term is the
// fraction that holds the quadrant.
procedure TJSTwoOverPiProduct.Distill;
begin
  var Carried: Double := FTerms[FLastTerm];
  var Position := 0;
  for var Term := FLastTerm downto 1 do
  begin
    const Scaled: Double = TWO_POW_MINUS24.Value * Carried;
    const Upper: Double = TJSDoubleWords.WholePart(Scaled);
    const Lower: Double = Carried - TWO_POW24.Value * Upper;

    FDigits[Position] := TJSDoubleWords.WholeCount(Lower);
    Carried := FTerms[Term - 1] + Upper;
    Inc(Position);
  end;

  FFraction := Carried;
end;

procedure TJSTwoOverPiProduct.TakeQuadrant;
begin
  const Scaled: Double = FFraction * TJSDoubleWords.PowerOfTwo(FExponent);
  const Eighths: Double = Scaled * EIGHTH;
  const WholeTurns: Double = TJSDoubleWords.WholePart(Eighths);
  const WithinTurn: Double = Scaled - EIGHT * WholeTurns;

  FQuadrant := TJSDoubleWords.WholeCount(WithinTurn);
  const WholeQuadrants: Double = FQuadrant;
  FFraction := WithinTurn - WholeQuadrants;

  const Top = FLastTerm - 1;
  const HasQuadrantBitsInTopDigit = (FExponent > 0);
  const EndsAtTopDigit = (FExponent = 0);
  FHalfMarker := 0;
  if HasQuadrantBitsInTopDigit then
  begin
    const Shift = DIGIT_BITS - FExponent;
    const QuadrantBits = FDigits[Top] shr Shift;

    Inc(FQuadrant, QuadrantBits);
    FDigits[Top] := FDigits[Top] - (QuadrantBits shl Shift);
    FHalfMarker := FDigits[Top] shr (Shift - 1);
  end
  else if EndsAtTopDigit then
  begin
    FHalfMarker := FDigits[Top] shr TOP_DIGIT_BIT;
  end
  else
  begin
    const IsHalfOrMore = (FFraction >= HALF);
    if IsHalfOrMore then
      FHalfMarker := 2;
  end;

  const IsAboveHalf = (FHalfMarker > 0);
  if IsAboveHalf then
    Complement;
end;

// A fraction above one half becomes one minus that fraction, and the remainder turns negative.
procedure TJSTwoOverPiProduct.Complement;
begin
  Inc(FQuadrant);

  var HasCarry := False;
  for var Index := 0 to FLastTerm - 1 do
  begin
    const Digit = FDigits[Index];
    const StartsCarry = ((not HasCarry) and (Digit <> 0));
    if HasCarry then
      FDigits[Index] := LARGEST_DIGIT - Digit
    else if StartsCarry then
      FDigits[Index] := DIGIT_BASE - Digit;

    HasCarry := (HasCarry or StartsCarry);
  end;

  const Top = FLastTerm - 1;
  const HasQuadrantBitsInTopDigit = (FExponent > 0);
  if HasQuadrantBitsInTopDigit then
  begin
    const KeptBits = DIGIT_BITS - FExponent;
    const Mask = (1 shl KeptBits) - 1;

    FDigits[Top] := FDigits[Top] and Mask;
  end;

  const IsHalfInFraction = (FHalfMarker = 2);
  if not IsHalfInFraction then
    Exit;

  FFraction := ONE - FFraction;
  if HasCarry then
    FFraction := FFraction - TJSDoubleWords.PowerOfTwo(FExponent);
end;

function TJSTwoOverPiProduct.NeedsMoreTerms: Boolean;
begin
  const HasFraction = (FFraction <> ZERO);
  if HasFraction then
    Exit(False);

  var Combined := 0;
  for var Index := FLastTerm - 1 downto INITIAL_TERMS do
  begin
    Combined := Combined or FDigits[Index];
  end;

  Result := (Combined = 0);
end;

procedure TJSTwoOverPiProduct.AddTerms;
begin
  var Count := 1;
  while FDigits[INITIAL_TERMS - Count] = 0 do
    Inc(Count);

  for var Term := FLastTerm + 1 to FLastTerm + Count do
  begin
    FFactors[FLastChunk + Term] := TWO_OVER_PI[FFirstDigit + Term];
    FTerms[Term] := TermOf(Term);
  end;

  Inc(FLastTerm, Count);
end;

// Leaves the digits without trailing zeros, with the fraction added as one or two more digits.
procedure TJSTwoOverPiProduct.SplitFraction;
begin
  const IsWhole = (FFraction = ZERO);
  if IsWhole then
  begin
    Dec(FLastTerm);
    Dec(FExponent, DIGIT_BITS);
    while FDigits[FLastTerm] = 0 do
    begin
      Dec(FLastTerm);
      Dec(FExponent, DIGIT_BITS);
    end;

    Exit;
  end;

  const Unscaled: Double = FFraction * TJSDoubleWords.PowerOfTwo(-FExponent);
  const NeedsTwoDigits = (Unscaled >= TWO_POW24.Value);
  if not NeedsTwoDigits then
  begin
    FDigits[FLastTerm] := TJSDoubleWords.WholeCount(Unscaled);
    Exit;
  end;

  const Scaled: Double = TWO_POW_MINUS24.Value * Unscaled;
  const Upper: Double = TJSDoubleWords.WholePart(Scaled);
  const Lower: Double = Unscaled - TWO_POW24.Value * Upper;

  FDigits[FLastTerm] := TJSDoubleWords.WholeCount(Lower);
  Inc(FLastTerm);
  Inc(FExponent, DIGIT_BITS);
  FDigits[FLastTerm] := TJSDoubleWords.WholeCount(Upper);
end;

function TJSTwoOverPiProduct.SumRemainder: TJSReducedAngle;
begin
  var Weight: Double := TJSDoubleWords.PowerOfTwo(FExponent);
  for var Index := FLastTerm downto 0 do
  begin
    const Digit: Double = FDigits[Index];

    FTerms[Index] := Weight * Digit;
    Weight := Weight * TWO_POW_MINUS24.Value;
  end;

  var Sums: TTermValues;
  for var Index := FLastTerm downto 0 do
  begin
    const LastPart = Min(LAST_PI_PART, FLastTerm - Index);

    var Sum: Double := ZERO;
    for var Part := 0 to LastPart do
    begin
      Sum := Sum + PI_OVER_TWO_PARTS[Part].Value * FTerms[Index + Part];
    end;
    Sums[FLastTerm - Index] := Sum;
  end;

  var Head: Double := ZERO;
  for var Index := FLastTerm downto 0 do
  begin
    Head := Head + Sums[Index];
  end;

  var Tail: Double := Sums[0] - Head;
  for var Index := 1 to FLastTerm do
  begin
    Tail := Tail + Sums[Index];
  end;

  const IsNegative = (FHalfMarker <> 0);
  if IsNegative then
  begin
    Head := -Head;
    Tail := -Tail;
  end;

  Result.Quadrant := FQuadrant and QUADRANT_MASK;
  Result.Head     := Head;
  Result.Tail     := Tail;
end;

{ TJSPiOverTwoReduction }

class function TJSPiOverTwoReduction.Reduce(const Value: Double): TJSReducedAngle;
begin
  const High = TJSDoubleWords.HighWord(Value);
  const SizeHigh = High and TJSDoubleWords.SIGN_MASK;

  const IsWithinQuarterPi = (SizeHigh <= QUARTER_PI_HIGH);
  if IsWithinQuarterPi then
  begin
    Result.Quadrant := 0;
    Result.Head     := Value;
    Result.Tail     := ZERO;
    Exit;
  end;

  const IsInfiniteOrNaN = (SizeHigh >= TJSDoubleWords.INFINITY_HIGH);
  if IsInfiniteOrNaN then
  begin
    Result.Quadrant := 0;
    Result.Head     := NaN;
    Result.Tail     := NaN;
    Exit;
  end;

  const Size: Double = Abs(Value);
  Result := ReduceSize(Size, SizeHigh);

  const IsNegative = (High < 0);
  if IsNegative then
  begin
    Result.Quadrant := -Result.Quadrant;
    Result.Head     := -Result.Head;
    Result.Tail     := -Result.Tail;
  end;
end;

class function TJSPiOverTwoReduction.ReduceSize(const Size: Double; const SizeHigh: Integer): TJSReducedAngle;
begin
  const IsOneQuarterTurn = (SizeHigh < THREE_QUARTER_PI_HIGH);
  if IsOneQuarterTurn then
  begin
    Result := ReduceByOne(Size, SizeHigh);
    Exit;
  end;

  const IsMedium = (SizeHigh <= MEDIUM_LIMIT_HIGH);
  if IsMedium then
  begin
    Result := ReduceMedium(Size, SizeHigh);
    Exit;
  end;

  var Product := TJSTwoOverPiProduct.Create(Size);

  Result := Product.Reduce;
end;

class function TJSPiOverTwoReduction.ReduceByOne(const Size: Double; const SizeHigh: Integer): TJSReducedAngle;
begin
  var Rest: Double := Size - FIRST_PART.Value;
  var Lost: Double := FIRST_REST.Value;

  // Next to pi/2 the first 33 bits of pi/2 cancel, and the next 33 are needed as well.
  const IsNextToHalfPi = (SizeHigh = HALF_PI_HIGH);
  if IsNextToHalfPi then
  begin
    Rest := Rest - SECOND_PART.Value;
    Lost := SECOND_REST.Value;
  end;

  const Head: Double = Rest - Lost;

  Result.Quadrant := 1;
  Result.Head     := Head;
  Result.Tail     := (Rest - Head) - Lost;
end;

class function TJSPiOverTwoReduction.ReduceMedium(const Size: Double; const SizeHigh: Integer): TJSReducedAngle;
begin
  const Turns: Double = Size * TWO_OVER_PI.Value + HALF;
  const Multiple = TJSDoubleWords.WholeCount(Turns);
  const Count: Double = Multiple;

  var Remainder: TPartialRemainder;
  Remainder.Rest := Size - Count * FIRST_PART.Value;
  Remainder.Lost := Count * FIRST_REST.Value;
  Remainder.Head := Remainder.Rest - Remainder.Lost;

  const IsTabled = (Multiple < TABLED_MULTIPLES);
  const IsAwayFromMultiple = (IsTabled and (SizeHigh <> MULTIPLE_HIGH[Multiple - 1]));
  if not IsAwayFromMultiple then
  begin
    const NeedsSecondPart = (LostBits(SizeHigh, Remainder.Head) > SECOND_PART_LOSS);
    if NeedsSecondPart then
    begin
      Remainder := SubtractNextPart(Count, Remainder, SECOND_PART.Value, SECOND_REST.Value);

      const NeedsThirdPart = (LostBits(SizeHigh, Remainder.Head) > THIRD_PART_LOSS);
      if NeedsThirdPart then
        Remainder := SubtractNextPart(Count, Remainder, THIRD_PART.Value, THIRD_REST.Value);
    end;
  end;

  Result.Quadrant := Multiple;
  Result.Head     := Remainder.Head;
  Result.Tail     := (Remainder.Rest - Remainder.Head) - Remainder.Lost;
end;

class function TJSPiOverTwoReduction.SubtractNextPart(const Count: Double; const Previous: TPartialRemainder;
                                                      const Part, PartRest: Double): TPartialRemainder;
begin
  const Before: Double = Previous.Rest;
  const Subtracted: Double = Count * Part;
  const Rest: Double = Before - Subtracted;
  const Lost: Double = Count * PartRest - ((Before - Rest) - Subtracted);

  Result.Rest := Rest;
  Result.Lost := Lost;
  Result.Head := Rest - Lost;
end;

class function TJSPiOverTwoReduction.LostBits(const SizeHigh: Integer; const Head: Double): Integer;
begin
  const SizeExponent = SizeHigh shr EXPONENT_SHIFT;
  const HeadHigh = TJSDoubleWords.HighWord(Head);
  const HeadExponent = (HeadHigh shr EXPONENT_SHIFT) and EXPONENT_MASK;

  Result := SizeExponent - HeadExponent;
end;

end.
