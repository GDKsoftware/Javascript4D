unit JS4D.DoubleWords;

// The two 32-bit halves of a Double, and the few operations on a Double that the strict math units share.
//
// Every operation here gives the same bits on Win32, Win64 and Linux64 when the caller runs inside
// TJSDoublePrecision: no expression holds a floating-point literal, and ScaleByPowerOfTwo reaches a result
// below the normal range with one multiplication, so that the scaling rounds once.
//
// ScaleByPowerOfTwo follows the scaling at the end of e_exp.c of fdlibm as it is maintained in the math library
// of FreeBSD:
//
// ====================================================
// Copyright (C) 2004 by Sun Microsystems, Inc. All rights reserved.
//
// Permission to use, copy, modify, and distribute this
// software is freely granted, provided that this notice
// is preserved.
// ====================================================

{$SCOPEDENUMS ON}
{$EXCESSPRECISION OFF}

interface

uses
  JS4D.Binary64;

type
  TJSDoubleWords = class
  private
    const
      WORD_BITS = 32;
      LOW_WORD_MASK = $FFFFFFFF;
      EXPONENT_SHIFT = 20;
      EXPONENT_BIAS_HIGH = 1023;
      LARGEST_EXPONENT = 1024;
      SMALLEST_DIRECT_EXPONENT = -1021;
      DEEP_SCALE = 1000;

      ONE: Double = 1;
      TWO: Double = 2;

      TWO_POW1023: TJSDoubleBits = (Bits: $7FE0000000000000);
      TWO_POW_MINUS1000: TJSDoubleBits = (Bits: $0170000000000000);
      ROUNDING_SHIFT: TJSDoubleBits = (Bits: $4338000000000000);

  public
    const
      SIGN_MASK = $7FFFFFFF;
      INFINITY_HIGH = $7FF00000;

    class function HighWord(const Value: Double): Integer; static; inline;
    class function LowWord(const Value: Double): Cardinal; static; inline;
    class function FromWords(const High: Integer; const Low: Cardinal): Double; static; inline;
    class function WithHighWord(const Value: Double; const High: Integer): Double; static; inline;
    class function WithoutLowWord(const Value: Double): Double; static; inline;
    class function IsNotANumber(const Value: Double): Boolean; static; inline;

    class function PowerOfTwo(const Exponent: Integer): Double; static; inline;
    class function ScaleByPowerOfTwo(const Value: Double; const Exponent: Integer): Double; static;
    class function RootOf(const Value: Double): Double; static;
    class function WholePart(const Value: Double): Double; static;
    class function WholeCount(const Value: Double): Integer; static;
  end;

implementation

{$IFDEF LINUX}
function CorrectlyRoundedSqrt(const Value: Double): Double; cdecl; external 'libm.so' name 'sqrt';
{$ENDIF}

{ TJSDoubleWords }

class function TJSDoubleWords.HighWord(const Value: Double): Integer;
begin
  var Parts: TJSDoubleBits;
  Parts.Value := Value;

  Result := Integer(Parts.Bits shr WORD_BITS);
end;

class function TJSDoubleWords.LowWord(const Value: Double): Cardinal;
begin
  var Parts: TJSDoubleBits;
  Parts.Value := Value;

  Result := Cardinal(Parts.Bits and LOW_WORD_MASK);
end;

class function TJSDoubleWords.FromWords(const High: Integer; const Low: Cardinal): Double;
begin
  var Parts: TJSDoubleBits;
  Parts.Bits := (UInt64(Cardinal(High)) shl WORD_BITS) or Low;

  Result := Parts.Value;
end;

class function TJSDoubleWords.WithHighWord(const Value: Double; const High: Integer): Double;
begin
  const Low = LowWord(Value);

  Result := FromWords(High, Low);
end;

class function TJSDoubleWords.WithoutLowWord(const Value: Double): Double;
begin
  const High = HighWord(Value);

  Result := FromWords(High, 0);
end;

class function TJSDoubleWords.IsNotANumber(const Value: Double): Boolean;
begin
  const High = HighWord(Value) and SIGN_MASK;
  const HasFullExponent = (High >= INFINITY_HIGH);
  const HasMantissa = ((High > INFINITY_HIGH) or (LowWord(Value) <> 0));

  Result := (HasFullExponent and HasMantissa);
end;

class function TJSDoubleWords.PowerOfTwo(const Exponent: Integer): Double;
begin
  const High = (EXPONENT_BIAS_HIGH + Exponent) shl EXPONENT_SHIFT;

  Result := FromWords(High, 0);
end;

class function TJSDoubleWords.ScaleByPowerOfTwo(const Value: Double; const Exponent: Integer): Double;
begin
  const IsLargest = (Exponent = LARGEST_EXPONENT);
  if IsLargest then
  begin
    const Doubled: Double = Value * TWO;

    Result := Doubled * TWO_POW1023.Value;
    Exit;
  end;

  const IsDirect = (Exponent >= SMALLEST_DIRECT_EXPONENT);
  if IsDirect then
  begin
    Result := Value * PowerOfTwo(Exponent);
    Exit;
  end;

  const Raised: Double = Value * PowerOfTwo(Exponent + DEEP_SCALE);

  Result := Raised * TWO_POW_MINUS1000.Value;
end;

// The square root of the RTL goes through 80 bits on Linux and can round twice; the one of the C library
// rounds once.
class function TJSDoubleWords.RootOf(const Value: Double): Double;
begin
  {$IFDEF LINUX}
  Result := CorrectlyRoundedSqrt(Value);
  {$ELSE}
  Result := System.Sqrt(Value);
  {$ENDIF}
end;

// The largest whole number not above Value, for a Value from zero to below 2^51. Adding one and a half times
// 2^52 leaves no room for a fraction, so the sum holds the nearest whole number.
class function TJSDoubleWords.WholePart(const Value: Double): Double;
begin
  const Shifted: Double = Value + ROUNDING_SHIFT.Value;
  const Nearest: Double = Shifted - ROUNDING_SHIFT.Value;

  const IsRoundedUp = (Nearest > Value);
  if IsRoundedUp then
    Result := Nearest - ONE
  else
    Result := Nearest;
end;

// WholePart as an Integer, for a Value from zero to below 2^31.
class function TJSDoubleWords.WholeCount(const Value: Double): Integer;
begin
  const Shifted: Double = Value + ROUNDING_SHIFT.Value;
  const Nearest = Integer(LowWord(Shifted));
  const NearestValue: Double = Nearest;

  const IsRoundedUp = (NearestValue > Value);
  if IsRoundedUp then
    Result := Nearest - 1
  else
    Result := Nearest;
end;

end.
