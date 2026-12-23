unit JS4D.StrictMath;

// Elementary functions computed in plain double precision, so that every platform returns the same bits.
//
// The algorithms and their coefficients follow fdlibm (and its log2 and log10 as maintained in FreeBSD):
//
// ====================================================
// Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.
//
// Developed at SunPro, a Sun Microsystems, Inc. business.
// Permission to use, copy, modify, and distribute this
// software is freely granted, provided that this notice
// is preserved.
// ====================================================
//
// How double precision is enforced:
// - Linux64 computes Double expressions in 80 bits unless EXCESSPRECISION is off; it is off in this unit.
// - Win32 computes in the 80-bit registers of the x87; TJSDoublePrecision narrows those registers to 53 bits
//   for the duration of a call. No RTL floating-point routine but Sqrt and Abs is called while they are
//   narrowed; the others lose accuracy there.
// - The square root of the RTL goes through 80 bits on Linux and can round twice; there the one of the C
//   library is called, which rounds once.
// - An inline variable without a type would be Extended, so every floating-point variable is declared Double.
// - A decimal literal is Extended on Win32 and Linux64, and an operator with an Extended operand computes in
//   80 bits whatever the switch says. No expression therefore holds a literal: every number is a typed Double
//   constant, and every coefficient is given by its bits.

{$SCOPEDENUMS ON}
{$EXCESSPRECISION OFF}

interface

uses
  JS4D.Binary64;

type
  TJSStrictMath = class
  private
    const
      WORD_BITS = 32;
      LOW_WORD_MASK = $FFFFFFFF;
      SIGN_MASK = $7FFFFFFF;
      MANTISSA_HIGH_MASK = $000FFFFF;
      EXPONENT_SHIFT = 20;
      EXPONENT_BIAS_HIGH = 1023;
      ONE_HIGH = $3FF00000;
      HALF_HIGH = $3FE00000;
      INFINITY_HIGH = $7FF00000;
      SMALLEST_NORMAL_HIGH = $00100000;
      OVERFLOW_HIGH = $40862E42;
      OVERFLOW_OF_HALF_HIGH = $408633CE;
      OVERFLOW_OF_HALF_LOW = $8FB9F87D;
      HALF_LN2_HIGH = $3FD62E42;
      ONE_AND_HALF_LN2_HIGH = $3FF0A2B2;
      TWENTY_TWO_HIGH = $40360000;
      TWO_HIGH = $40000000;
      TWO_POW28_HIGH = $41B00000;
      TWO_POW_MINUS28_HIGH = $3E300000;
      TWO_POW_MINUS54_HIGH = $3C900000;
      TWO_POW_MINUS55_HIGH = $3C800000;
      SCALED_EXPONENT_SHIFT = 54;
      LARGEST_EXPONENT = 1024;
      SMALLEST_DIRECT_EXPONENT = -1021;
      DEEP_SCALE = 1000;

      QUARTER: Double = 0.25;
      HALF: Double = 0.5;
      ONE: Double = 1;
      TWO: Double = 2;
      THREE: Double = 3;
      SIX: Double = 6;

      LN2_HI: TJSDoubleBits = (Bits: $3FE62E42FEE00000);
      LN2_LO: TJSDoubleBits = (Bits: $3DEA39EF35793C76);
      LN2: TJSDoubleBits = (Bits: $3FE62E42FEFA39EF);
      INV_LN2: TJSDoubleBits = (Bits: $3FF71547652B82FE);
      ROUNDING_SHIFT: TJSDoubleBits = (Bits: $4338000000000000);
      TWO_POW54: TJSDoubleBits = (Bits: $4350000000000000);
      TWO_POW1023: TJSDoubleBits = (Bits: $7FE0000000000000);
      TWO_POW_MINUS1000: TJSDoubleBits = (Bits: $0170000000000000);
      EXP_OVERFLOW: TJSDoubleBits = (Bits: $40862E42FEFA39EF);
      EXP_UNDERFLOW: TJSDoubleBits = (Bits: $C0874910D52D3051);
      ONE_THIRD: TJSDoubleBits = (Bits: $3FD5555555555555);
      TWO_THIRDS: TJSDoubleBits = (Bits: $3FE5555555555555);

      EULER: TJSDoubleBits = (Bits: $4005BF0A8B145769);
      EXP_P1: TJSDoubleBits = (Bits: $3FC555555555553E);
      EXP_P2: TJSDoubleBits = (Bits: $BF66C16C16BEBD93);
      EXP_P3: TJSDoubleBits = (Bits: $3F11566AAF25DE2C);
      EXP_P4: TJSDoubleBits = (Bits: $BEBBBD41C5D26BF1);
      EXP_P5: TJSDoubleBits = (Bits: $3E66376972BEA4D0);

      EXPM1_Q1: TJSDoubleBits = (Bits: $BFA11111111110F4);
      EXPM1_Q2: TJSDoubleBits = (Bits: $3F5A01A019FE5585);
      EXPM1_Q3: TJSDoubleBits = (Bits: $BF14CE199EAADBB7);
      EXPM1_Q4: TJSDoubleBits = (Bits: $3ED0CFCA86E65239);
      EXPM1_Q5: TJSDoubleBits = (Bits: $BE8AFDB76E09C32D);
      EXPM1_SATURATION_HIGH = $4043687A;
      EXPM1_LARGE_EXPONENT = 56;
      EXPM1_SMALL_EXPONENT = 20;

      LOG_G1: TJSDoubleBits = (Bits: $3FE5555555555593);
      LOG_G2: TJSDoubleBits = (Bits: $3FD999999997FA04);
      LOG_G3: TJSDoubleBits = (Bits: $3FD2492494229359);
      LOG_G4: TJSDoubleBits = (Bits: $3FCC71C51D8E78AF);
      LOG_G5: TJSDoubleBits = (Bits: $3FC7466496CB03DE);
      LOG_G6: TJSDoubleBits = (Bits: $3FC39A09D078C69F);
      LOG_G7: TJSDoubleBits = (Bits: $3FC2F112DF3E5244);
      LOG_SPLIT_OFFSET = $95F64;
      LOG_LOWER_BRANCH = $6147A;
      LOG_UPPER_BRANCH = $6B851;

      LOG1P_SQRT2_MINUS_ONE_HIGH = $3FDA827A;
      LOG1P_SQRT2_HALF_MINUS_ONE_HIGH = Integer($BFD2BEC4);
      LOG1P_TINY_HIGH = $3E200000;
      LOG1P_EXACT_SUM_HIGH = $43400000;
      LOG1P_SQRT2_MANTISSA = $6A09E;

      INV_LN2_HI: TJSDoubleBits = (Bits: $3FF7154765200000);
      INV_LN2_LO: TJSDoubleBits = (Bits: $3DE705FC2EEFA200);
      INV_LN10_HI: TJSDoubleBits = (Bits: $3FDBCB7B15200000);
      INV_LN10_LO: TJSDoubleBits = (Bits: $3DBB9438CA9AADD5);
      LOG10_OF_2_HI: TJSDoubleBits = (Bits: $3FD34413509F6000);
      LOG10_OF_2_LO: TJSDoubleBits = (Bits: $3D59FEF311F12B36);

      CBRT_NORMAL_OFFSET = 715094163;
      CBRT_SUBNORMAL_OFFSET = 696219795;
      CBRT_C: TJSDoubleBits = (Bits: $3FE15F15F15F15F1);
      CBRT_D: TJSDoubleBits = (Bits: $BFE691DE2532C834);
      CBRT_E: TJSDoubleBits = (Bits: $3FF6A0EA0EA0EA0F);
      CBRT_F: TJSDoubleBits = (Bits: $3FF9B6DB6DB6DB6E);
      CBRT_G: TJSDoubleBits = (Bits: $3FD6DB6DB6DB6DB7);

      HALVES_SPLITTER: Double = 134217729;

    type
      TReducedLog = record
        Fraction: Double;
        HalfSquare: Double;
        Remainder: Double;
        Exponent: Double;
        IsOne: Boolean;
      end;

      TLn2Reduction = record
        Upper: Double;
        Lower: Double;
        Multiple: Integer;
      end;

      // A power of two too large or too small for one Double, as two factors to multiply by in turn.
      TTwoStepScale = record
        First: Double;
        Second: Double;
      end;

      TExactProduct = record
        Rounded: Double;
        Remainder: Double;
      end;

    class function HighWord(const Value: Double): Integer; static; inline;
    class function LowWord(const Value: Double): Cardinal; static; inline;
    class function FromWords(const High: Integer; const Low: Cardinal): Double; static; inline;
    class function WithHighWord(const Value: Double; const High: Integer): Double; static; inline;
    class function Magnitude(const Value: Double): Double; static; inline;
    class function IsNotANumber(const Value: Double): Boolean; static; inline;
    class function WithSignOf(const Size, SignSource: Double): Double; static; inline;
    class function PowerOfTwo(const Exponent: Integer): Double; static; inline;
    class function ScaleByPowerOfTwo(const Value: Double; const Exponent: Integer): Double; static;
    class function NearestLn2Multiple(const Value: Double): Integer; static;
    class function ReduceByLn2(const Value: Double): TLn2Reduction; static;
    class function LogPolynomial(const Ratio: Double): Double; static;
    class function ReduceForLog(const Value: Double): TReducedLog; static;
    class function HalfExpOfLarge(const Size: Double): Double; static;
    class function RootOf(const Value: Double): Double; static;
    class function BinaryExponent(const Value: Double): Integer; static;
    class function CreateTwoStepScale(const Exponent: Integer): TTwoStepScale; static;
    class function ExactSquare(const Value: Double): TExactProduct; static;
    class function HypotKernel(const Values: TArray<Double>; const Largest: Double): Double; static;
    class function SqrtKernel(const Value: Double): Double; static;
    class function Expm1Scaled(const Reduced, Correction: Double; const Exponent: Integer): Double; static;

    class function ExpKernel(const Value: Double): Double; static;
    class function LogKernel(const Value: Double): Double; static;
    class function Expm1Kernel(const Value: Double): Double; static;
    class function Log1pKernel(const Value: Double): Double; static;
    class function Log2Kernel(const Value: Double): Double; static;
    class function Log10Kernel(const Value: Double): Double; static;
    class function SinhKernel(const Value: Double): Double; static;
    class function CoshKernel(const Value: Double): Double; static;
    class function TanhKernel(const Value: Double): Double; static;
    class function AsinhKernel(const Value: Double): Double; static;
    class function AcoshKernel(const Value: Double): Double; static;
    class function AtanhKernel(const Value: Double): Double; static;
    class function CbrtKernel(const Value: Double): Double; static;

  public
    class function Exp(const Value: Double): Double; static;
    class function Log(const Value: Double): Double; static;
    class function Expm1(const Value: Double): Double; static;
    class function Log1p(const Value: Double): Double; static;
    class function Log2(const Value: Double): Double; static;
    class function Log10(const Value: Double): Double; static;
    class function Sinh(const Value: Double): Double; static;
    class function Cosh(const Value: Double): Double; static;
    class function Tanh(const Value: Double): Double; static;
    class function Asinh(const Value: Double): Double; static;
    class function Acosh(const Value: Double): Double; static;
    class function Atanh(const Value: Double): Double; static;
    class function Cbrt(const Value: Double): Double; static;
    class function Sqrt(const Value: Double): Double; static;
    class function Hypot(const Values: TArray<Double>; const Largest: Double): Double; static;
  end;

implementation

uses
  JS4D.DoublePrecision,
  System.Math;

{$IFDEF LINUX}
function CorrectlyRoundedSqrt(const Value: Double): Double; cdecl; external 'libm.so' name 'sqrt';
{$ENDIF}

{ TJSStrictMath }

class function TJSStrictMath.HighWord(const Value: Double): Integer;
begin
  var Parts: TJSDoubleBits;
  Parts.Value := Value;

  Result := Integer(Parts.Bits shr WORD_BITS);
end;

class function TJSStrictMath.LowWord(const Value: Double): Cardinal;
begin
  var Parts: TJSDoubleBits;
  Parts.Value := Value;

  Result := Cardinal(Parts.Bits and LOW_WORD_MASK);
end;

class function TJSStrictMath.FromWords(const High: Integer; const Low: Cardinal): Double;
begin
  var Parts: TJSDoubleBits;
  Parts.Bits := (UInt64(Cardinal(High)) shl WORD_BITS) or Low;

  Result := Parts.Value;
end;

class function TJSStrictMath.WithHighWord(const Value: Double; const High: Integer): Double;
begin
  const Low = LowWord(Value);

  Result := FromWords(High, Low);
end;

class function TJSStrictMath.Magnitude(const Value: Double): Double;
begin
  Result := Abs(Value);
end;

class function TJSStrictMath.IsNotANumber(const Value: Double): Boolean;
begin
  const High = HighWord(Value) and SIGN_MASK;
  const HasFullExponent = (High >= INFINITY_HIGH);
  const HasMantissa = ((High > INFINITY_HIGH) or (LowWord(Value) <> 0));

  Result := (HasFullExponent and HasMantissa);
end;

class function TJSStrictMath.WithSignOf(const Size, SignSource: Double): Double;
begin
  const IsNegative = (HighWord(SignSource) < 0);
  if IsNegative then
    Result := -Size
  else
    Result := Size;
end;

class function TJSStrictMath.PowerOfTwo(const Exponent: Integer): Double;
begin
  const High = (EXPONENT_BIAS_HIGH + Exponent) shl EXPONENT_SHIFT;

  Result := FromWords(High, 0);
end;

class function TJSStrictMath.RootOf(const Value: Double): Double;
begin
  {$IFDEF LINUX}
  Result := CorrectlyRoundedSqrt(Value);
  {$ELSE}
  Result := System.Sqrt(Value);
  {$ENDIF}
end;

class function TJSStrictMath.ScaleByPowerOfTwo(const Value: Double; const Exponent: Integer): Double;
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

// Adding one and a half times 2^52 leaves no room for a fraction, so the sum holds the nearest whole number in
// its low half.
class function TJSStrictMath.NearestLn2Multiple(const Value: Double): Integer;
begin
  const Scaled: Double = INV_LN2.Value * Value;
  const Shifted: Double = Scaled + ROUNDING_SHIFT.Value;
  const RoundedWord = LowWord(Shifted);

  Result := Integer(RoundedWord);
end;

// Writes Value as Multiple * ln 2 + (Upper - Lower) with the remainder at most half of ln 2.
class function TJSStrictMath.ReduceByLn2(const Value: Double): TLn2Reduction;
begin
  const High = HighWord(Value);
  const IsNegative = (High < 0);
  const Size = High and SIGN_MASK;

  const IsReduced = (Size <= HALF_LN2_HIGH);
  if IsReduced then
  begin
    Result.Upper := Value;
    Result.Lower := 0;
    Result.Multiple := 0;
    Exit;
  end;

  const IsSingleStep = (Size < ONE_AND_HALF_LN2_HIGH);
  if IsSingleStep and IsNegative then
  begin
    Result.Upper := Value + LN2_HI.Value;
    Result.Lower := -LN2_LO.Value;
    Result.Multiple := -1;
    Exit;
  end;

  if IsSingleStep then
  begin
    Result.Upper := Value - LN2_HI.Value;
    Result.Lower := LN2_LO.Value;
    Result.Multiple := 1;
    Exit;
  end;

  const Multiple = NearestLn2Multiple(Value);
  const Count: Double = Multiple;

  Result.Upper := Value - Count * LN2_HI.Value;
  Result.Lower := Count * LN2_LO.Value;
  Result.Multiple := Multiple;
end;

class function TJSStrictMath.ExpKernel(const Value: Double): Double;
begin
  const High = HighWord(Value);
  const Size = High and SIGN_MASK;

  const IsBeyondRange = (Size >= OVERFLOW_HIGH);
  if IsBeyondRange then
  begin
    if IsNotANumber(Value) then
      Exit(Value);

    const Overflows = (Value > EXP_OVERFLOW.Value);
    if Overflows then
      Exit(Infinity);

    const Underflows = (Value < EXP_UNDERFLOW.Value);
    if Underflows then
      Exit(0);
  end;

  const IsTiny = (Size < TWO_POW_MINUS28_HIGH);
  if IsTiny then
  begin
    Result := ONE + Value;
    Exit;
  end;

  // The series ends one unit in the last place above e for an argument of one.
  const IsOne = (Value = 1);
  if IsOne then
    Exit(EULER.Value);

  const Reduction = ReduceByLn2(Value);
  const Upper: Double = Reduction.Upper;
  const Lower: Double = Reduction.Lower;
  const Exponent = Reduction.Multiple;
  const Reduced: Double = Upper - Lower;

  const Square: Double = Reduced * Reduced;
  const HighTerms: Double = EXP_P4.Value + Square * EXP_P5.Value;
  const Series: Double = EXP_P1.Value + Square * (EXP_P2.Value + Square * (EXP_P3.Value + Square * HighTerms));
  const Correction: Double = Reduced - Square * Series;

  const IsUnscaled = (Exponent = 0);
  if IsUnscaled then
  begin
    Result := ONE - ((Reduced * Correction) / (Correction - TWO) - Reduced);
    Exit;
  end;

  const Fraction: Double = ONE - ((Lower - (Reduced * Correction) / (TWO - Correction)) - Upper);

  Result := ScaleByPowerOfTwo(Fraction, Exponent);
end;

class function TJSStrictMath.LogPolynomial(const Ratio: Double): Double;
begin
  const Square: Double = Ratio * Ratio;
  const Fourth: Double = Square * Square;
  const EvenTerms: Double = Fourth * (LOG_G2.Value + Fourth * (LOG_G4.Value + Fourth * LOG_G6.Value));
  const HighOddTerms: Double = LOG_G5.Value + Fourth * LOG_G7.Value;
  const OddTerms: Double = Square * (LOG_G1.Value + Fourth * (LOG_G3.Value + Fourth * HighOddTerms));

  Result := OddTerms + EvenTerms;
end;

class function TJSStrictMath.LogKernel(const Value: Double): Double;
begin
  var Scaled: Double := Value;
  var High := HighWord(Scaled);
  var Exponent := 0;

  const IsBelowNormal = (High < SMALLEST_NORMAL_HIGH);
  if IsBelowNormal then
  begin
    const IsZero = (((High and SIGN_MASK) or Integer(LowWord(Scaled))) = 0);
    if IsZero then
      Exit(NegInfinity);

    const IsNegative = (High < 0);
    if IsNegative then
      Exit(NaN);

    Exponent := -SCALED_EXPONENT_SHIFT;
    Scaled := Scaled * TWO_POW54.Value;
    High := HighWord(Scaled);
  end;

  const IsInfiniteOrNaN = (High >= INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(Value);

  Exponent := Exponent + (High shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const Mantissa = High and MANTISSA_HIGH_MASK;
  const Carry = (Mantissa + LOG_SPLIT_OFFSET) and SMALLEST_NORMAL_HIGH;
  Scaled := WithHighWord(Scaled, Mantissa or (Carry xor ONE_HIGH));
  Exponent := Exponent + (Carry shr EXPONENT_SHIFT);

  const Fraction: Double = Scaled - ONE;
  const Count: Double = Exponent;
  const IsWholePower = (Exponent = 0);

  const IsNearOne = ((MANTISSA_HIGH_MASK and (2 + Mantissa)) < 3);
  if IsNearOne then
  begin
    const IsExactlyOne = (Fraction = 0);
    if IsExactlyOne and IsWholePower then
      Exit(0);

    if IsExactlyOne then
    begin
      Result := Count * LN2_HI.Value + Count * LN2_LO.Value;
      Exit;
    end;

    const ShortSeries: Double = Fraction * Fraction * (HALF - ONE_THIRD.Value * Fraction);
    if IsWholePower then
      Result := Fraction - ShortSeries
    else
      Result := Count * LN2_HI.Value - ((ShortSeries - Count * LN2_LO.Value) - Fraction);

    Exit;
  end;

  const Ratio: Double = Fraction / (TWO + Fraction);
  const Series: Double = LogPolynomial(Ratio);

  const UsesHalfSquare = (((Mantissa - LOG_LOWER_BRANCH) or (LOG_UPPER_BRANCH - Mantissa)) > 0);
  if UsesHalfSquare then
  begin
    const HalfSquare: Double = HALF * Fraction * Fraction;
    const Product: Double = Ratio * (HalfSquare + Series);
    if IsWholePower then
      Result := Fraction - (HalfSquare - Product)
    else
      Result := Count * LN2_HI.Value - ((HalfSquare - (Product + Count * LN2_LO.Value)) - Fraction);

    Exit;
  end;

  if IsWholePower then
    Result := Fraction - Ratio * (Fraction - Series)
  else
    Result := Count * LN2_HI.Value - ((Ratio * (Fraction - Series) - Count * LN2_LO.Value) - Fraction);
end;

class function TJSStrictMath.Expm1Scaled(const Reduced, Correction: Double; const Exponent: Integer): Double;
begin
  const IsMinusOne = (Exponent = -1);
  if IsMinusOne then
  begin
    Result := HALF * (Reduced - Correction) - HALF;
    Exit;
  end;

  const IsOne = (Exponent = 1);
  const IsBelowQuarter = (Reduced < -QUARTER);
  if IsOne and IsBelowQuarter then
  begin
    Result := -TWO * (Correction - (Reduced + HALF));
    Exit;
  end;

  if IsOne then
  begin
    Result := ONE + TWO * (Reduced - Correction);
    Exit;
  end;

  const IsFarFromOne = ((Exponent <= -2) or (Exponent > EXPM1_LARGE_EXPONENT));
  if IsFarFromOne then
  begin
    const Whole: Double = ONE - (Correction - Reduced);
    const ScaledWhole: Double = ScaleByPowerOfTwo(Whole, Exponent);

    Result := ScaledWhole - ONE;
    Exit;
  end;

  const IsSmallExponent = (Exponent < EXPM1_SMALL_EXPONENT);
  if IsSmallExponent then
  begin
    const Complement: Double = FromWords(ONE_HIGH - ($200000 shr Exponent), 0);
    const Sum: Double = Complement - (Correction - Reduced);

    Result := ScaleByPowerOfTwo(Sum, Exponent);
    Exit;
  end;

  const Inverse: Double = PowerOfTwo(-Exponent);
  const Partial: Double = Reduced - (Correction + Inverse);
  const Shifted: Double = Partial + ONE;

  Result := ScaleByPowerOfTwo(Shifted, Exponent);
end;

class function TJSStrictMath.Expm1Kernel(const Value: Double): Double;
begin
  const High = HighWord(Value);
  const IsNegative = (High < 0);
  const Size = High and SIGN_MASK;

  const IsSaturating = (Size >= EXPM1_SATURATION_HIGH);
  if IsSaturating then
  begin
    if IsNotANumber(Value) then
      Exit(Value);

    const Overflows = (Value > EXP_OVERFLOW.Value);
    if Overflows then
      Exit(Infinity);

    if IsNegative then
      Exit(-1);
  end;

  const IsTiny = (Size < TWO_POW_MINUS54_HIGH);
  if IsTiny then
    Exit(Value);

  const Reduction = ReduceByLn2(Value);
  const Exponent = Reduction.Multiple;
  const Reduced: Double = Reduction.Upper - Reduction.Lower;
  const Tail: Double = (Reduction.Upper - Reduced) - Reduction.Lower;

  const HalfReduced: Double = HALF * Reduced;
  const HalfSquare: Double = Reduced * HalfReduced;
  const HighTerms: Double = EXPM1_Q4.Value + HalfSquare * EXPM1_Q5.Value;
  const MiddleTerms: Double = EXPM1_Q2.Value + HalfSquare * (EXPM1_Q3.Value + HalfSquare * HighTerms);
  const Series: Double = ONE + HalfSquare * (EXPM1_Q1.Value + HalfSquare * MiddleTerms);
  const Remainder: Double = THREE - Series * HalfReduced;
  const Quotient: Double = HalfSquare * ((Series - Remainder) / (SIX - Reduced * Remainder));

  const IsUnscaled = (Exponent = 0);
  if IsUnscaled then
  begin
    Result := Reduced - (Reduced * Quotient - HalfSquare);
    Exit;
  end;

  const Corrected: Double = (Reduced * (Quotient - Tail) - Tail) - HalfSquare;

  Result := Expm1Scaled(Reduced, Corrected, Exponent);
end;

class function TJSStrictMath.Log1pKernel(const Value: Double): Double;
begin
  const High = HighWord(Value);
  const Size = High and SIGN_MASK;

  var Fraction: Double := 0;
  var Correction: Double := 0;
  var Exponent := 1;
  var Mantissa := 0;

  const IsBelowSqrt2 = (High < LOG1P_SQRT2_MINUS_ONE_HIGH);
  if IsBelowSqrt2 then
  begin
    const IsAtOrBelowMinusOne = (Size >= ONE_HIGH);
    if IsAtOrBelowMinusOne then
    begin
      const IsMinusOne = (Value = -1);
      if IsMinusOne then
        Exit(NegInfinity);

      Exit(NaN);
    end;

    const IsTiny = (Size < LOG1P_TINY_HIGH);
    if IsTiny then
    begin
      const IsNegligible = (Size < TWO_POW_MINUS54_HIGH);
      if IsNegligible then
        Exit(Value);

      Result := Value - Value * Value * HALF;
      Exit;
    end;

    const IsWithoutReduction = ((High > 0) or (High <= LOG1P_SQRT2_HALF_MINUS_ONE_HIGH));
    if IsWithoutReduction then
    begin
      Exponent := 0;
      Fraction := Value;
      Mantissa := 1;
    end;
  end;

  const IsInfiniteOrNaN = (High >= INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(Value);

  const NeedsReduction = (Exponent <> 0);
  if NeedsReduction then
  begin
    var Shifted: Double;
    const IsSumInexact = (High < LOG1P_EXACT_SUM_HIGH);
    if IsSumInexact then
    begin
      Shifted := ONE + Value;
      Exponent := (HighWord(Shifted) shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
      const IsAtLeastTwo = (Exponent > 0);
      if IsAtLeastTwo then
        Correction := ONE - (Shifted - Value)
      else
        Correction := Value - (Shifted - ONE);

      Correction := Correction / Shifted;
    end
    else
    begin
      Shifted := Value;
      Exponent := (HighWord(Shifted) shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
    end;

    Mantissa := HighWord(Shifted) and MANTISSA_HIGH_MASK;
    const IsBelowSqrt2Mantissa = (Mantissa < LOG1P_SQRT2_MANTISSA);
    if IsBelowSqrt2Mantissa then
    begin
      Shifted := WithHighWord(Shifted, Mantissa or ONE_HIGH);
    end
    else
    begin
      Exponent := Exponent + 1;
      Shifted := WithHighWord(Shifted, Mantissa or HALF_HIGH);
      Mantissa := (SMALLEST_NORMAL_HIGH - Mantissa) shr 2;
    end;

    Fraction := Shifted - ONE;
  end;

  const Count: Double = Exponent;
  const IsWholePower = (Exponent = 0);
  const HalfSquare: Double = HALF * Fraction * Fraction;

  const IsNearOne = (Mantissa = 0);
  if IsNearOne then
  begin
    const IsExactlyOne = (Fraction = 0);
    if IsExactlyOne and IsWholePower then
      Exit(0);

    if IsExactlyOne then
    begin
      Result := Count * LN2_HI.Value + (Correction + Count * LN2_LO.Value);
      Exit;
    end;

    const ShortSeries: Double = HalfSquare * (ONE - TWO_THIRDS.Value * Fraction);
    if IsWholePower then
      Result := Fraction - ShortSeries
    else
      Result := Count * LN2_HI.Value - ((ShortSeries - (Count * LN2_LO.Value + Correction)) - Fraction);

    Exit;
  end;

  const Ratio: Double = Fraction / (TWO + Fraction);
  const Square: Double = Ratio * Ratio;
  const HighTerms: Double = LOG_G6.Value + Square * LOG_G7.Value;
  const MiddleTerms: Double = LOG_G3.Value + Square * (LOG_G4.Value + Square * (LOG_G5.Value + Square * HighTerms));
  const Series: Double = Square * (LOG_G1.Value + Square * (LOG_G2.Value + Square * MiddleTerms));
  const Product: Double = Ratio * (HalfSquare + Series);

  if IsWholePower then
    Result := Fraction - (HalfSquare - Product)
  else
    Result := Count * LN2_HI.Value - ((HalfSquare - (Product + (Count * LN2_LO.Value + Correction))) - Fraction);
end;

class function TJSStrictMath.ReduceForLog(const Value: Double): TReducedLog;
begin
  var Scaled: Double := Value;
  var High := HighWord(Scaled);
  var Exponent := 0;

  const IsBelowNormal = (High < SMALLEST_NORMAL_HIGH);
  if IsBelowNormal then
  begin
    Exponent := -SCALED_EXPONENT_SHIFT;
    Scaled := Scaled * TWO_POW54.Value;
    High := HighWord(Scaled);
  end;

  Result.IsOne := ((High = ONE_HIGH) and (LowWord(Scaled) = 0) and (Exponent = 0));

  Exponent := Exponent + (High shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const Mantissa = High and MANTISSA_HIGH_MASK;
  const Carry = (Mantissa + LOG_SPLIT_OFFSET) and SMALLEST_NORMAL_HIGH;
  Scaled := WithHighWord(Scaled, Mantissa or (Carry xor ONE_HIGH));
  Exponent := Exponent + (Carry shr EXPONENT_SHIFT);

  const Fraction: Double = Scaled - ONE;
  const HalfSquare: Double = HALF * Fraction * Fraction;
  const Ratio: Double = Fraction / (TWO + Fraction);
  const Series: Double = LogPolynomial(Ratio);

  Result.Fraction := Fraction;
  Result.HalfSquare := HalfSquare;
  Result.Remainder := Ratio * (HalfSquare + Series);
  Result.Exponent := Exponent;
end;

class function TJSStrictMath.Log2Kernel(const Value: Double): Double;
begin
  const High = HighWord(Value);
  const IsZero = (((High and SIGN_MASK) or Integer(LowWord(Value))) = 0);
  if IsZero then
    Exit(NegInfinity);

  const IsNegative = (High < 0);
  if IsNegative then
    Exit(NaN);

  const IsInfiniteOrNaN = (High >= INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(Value);

  const Reduced = ReduceForLog(Value);
  if Reduced.IsOne then
    Exit(0);

  const UpperHigh = HighWord(Reduced.Fraction - Reduced.HalfSquare);
  const Upper: Double = FromWords(UpperHigh, 0);
  const Lower: Double = (Reduced.Fraction - Upper) - Reduced.HalfSquare + Reduced.Remainder;
  const UpperProduct: Double = Upper * INV_LN2_HI.Value;
  const LowerProduct: Double = (Lower + Upper) * INV_LN2_LO.Value + Lower * INV_LN2_HI.Value;

  const Sum: Double = Reduced.Exponent + UpperProduct;
  const Tail: Double = LowerProduct + ((Reduced.Exponent - Sum) + UpperProduct);

  Result := Tail + Sum;
end;

class function TJSStrictMath.Log10Kernel(const Value: Double): Double;
begin
  const High = HighWord(Value);
  const IsZero = (((High and SIGN_MASK) or Integer(LowWord(Value))) = 0);
  if IsZero then
    Exit(NegInfinity);

  const IsNegative = (High < 0);
  if IsNegative then
    Exit(NaN);

  const IsInfiniteOrNaN = (High >= INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(Value);

  const Reduced = ReduceForLog(Value);
  if Reduced.IsOne then
    Exit(0);

  const UpperHigh = HighWord(Reduced.Fraction - Reduced.HalfSquare);
  const Upper: Double = FromWords(UpperHigh, 0);
  const Lower: Double = (Reduced.Fraction - Upper) - Reduced.HalfSquare + Reduced.Remainder;
  const UpperProduct: Double = Upper * INV_LN10_HI.Value;
  const ExponentPart: Double = Reduced.Exponent * LOG10_OF_2_HI.Value;
  const ExponentTail: Double = Reduced.Exponent * LOG10_OF_2_LO.Value;
  const LowerProduct: Double = ExponentTail + (Lower + Upper) * INV_LN10_LO.Value + Lower * INV_LN10_HI.Value;

  const Sum: Double = ExponentPart + UpperProduct;
  const Tail: Double = LowerProduct + ((ExponentPart - Sum) + UpperProduct);

  Result := Tail + Sum;
end;

class function TJSStrictMath.HalfExpOfLarge(const Size: Double): Double;
begin
  const High = HighWord(Size);
  const IsExpFinite = (High < OVERFLOW_HIGH);
  if IsExpFinite then
  begin
    Result := HALF * ExpKernel(Size);
    Exit;
  end;

  const IsAtLastWord = (High = OVERFLOW_OF_HALF_HIGH);
  const IsLowWordInRange = (LowWord(Size) <= OVERFLOW_OF_HALF_LOW);
  const IsBelowOverflow = ((High < OVERFLOW_OF_HALF_HIGH) or (IsAtLastWord and IsLowWordInRange));
  if IsBelowOverflow then
  begin
    const Root: Double = ExpKernel(HALF * Size);
    const HalfRoot: Double = HALF * Root;

    Result := HalfRoot * Root;
    Exit;
  end;

  Result := Infinity;
end;

class function TJSStrictMath.SinhKernel(const Value: Double): Double;
begin
  const Size = HighWord(Value) and SIGN_MASK;
  const IsInfiniteOrNaN = (Size >= INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(Value);

  const Positive: Double = Magnitude(Value);

  const IsModerate = (Size < TWENTY_TWO_HIGH);
  if not IsModerate then
  begin
    const LargeHalf: Double = HalfExpOfLarge(Positive);

    Result := WithSignOf(LargeHalf, Value);
    Exit;
  end;

  const IsTiny = (Size < TWO_POW_MINUS28_HIGH);
  if IsTiny then
    Exit(Value);

  const Growth: Double = Expm1Kernel(Positive);
  var HalfDifference: Double;
  const IsBelowOne = (Size < ONE_HIGH);
  if IsBelowOne then
    HalfDifference := HALF * (TWO * Growth - Growth * Growth / (Growth + ONE))
  else
    HalfDifference := HALF * (Growth + Growth / (Growth + ONE));

  Result := WithSignOf(HalfDifference, Value);
end;

class function TJSStrictMath.CoshKernel(const Value: Double): Double;
begin
  const Size = HighWord(Value) and SIGN_MASK;
  if IsNotANumber(Value) then
    Exit(Value);

  const IsInfinity = (Size >= INFINITY_HIGH);
  if IsInfinity then
    Exit(Infinity);

  const Positive: Double = Magnitude(Value);

  const IsSmall = (Size <= HALF_LN2_HIGH);
  if IsSmall then
  begin
    const Growth: Double = Expm1Kernel(Positive);
    const Shifted: Double = ONE + Growth;
    const IsNegligible = (Size < TWO_POW_MINUS55_HIGH);
    if IsNegligible then
      Exit(Shifted);

    Result := ONE + (Growth * Growth) / (Shifted + Shifted);
    Exit;
  end;

  const IsModerate = (Size < TWENTY_TWO_HIGH);
  if IsModerate then
  begin
    const Rising: Double = ExpKernel(Positive);

    Result := HALF * Rising + HALF / Rising;
    Exit;
  end;

  Result := HalfExpOfLarge(Positive);
end;

class function TJSStrictMath.TanhKernel(const Value: Double): Double;
begin
  const Size = HighWord(Value) and SIGN_MASK;
  if IsNotANumber(Value) then
    Exit(Value);

  const IsSaturated = (Size >= TWENTY_TWO_HIGH);
  if IsSaturated then
  begin
    Result := WithSignOf(1, Value);
    Exit;
  end;

  const IsNegligible = (Size < TWO_POW_MINUS55_HIGH);
  if IsNegligible then
    Exit(Value);

  const Positive: Double = Magnitude(Value);
  var Ratio: Double;
  const IsAtLeastOne = (Size >= ONE_HIGH);
  if IsAtLeastOne then
  begin
    const Growth: Double = Expm1Kernel(TWO * Positive);
    Ratio := ONE - TWO / (Growth + TWO);
  end
  else
  begin
    const Decay: Double = Expm1Kernel(-TWO * Positive);
    Ratio := -Decay / (Decay + TWO);
  end;

  Result := WithSignOf(Ratio, Value);
end;

class function TJSStrictMath.AsinhKernel(const Value: Double): Double;
begin
  const Size = HighWord(Value) and SIGN_MASK;
  const IsInfiniteOrNaN = (Size >= INFINITY_HIGH);
  const IsTiny = (Size < TWO_POW_MINUS28_HIGH);
  if IsInfiniteOrNaN or IsTiny then
    Exit(Value);

  const Positive: Double = Magnitude(Value);
  var Area: Double;

  const IsHuge = (Size > TWO_POW28_HIGH);
  const IsAboveTwo = (Size > TWO_HIGH);
  if IsHuge then
  begin
    Area := LogKernel(Positive) + LN2.Value;
  end
  else if IsAboveTwo then
  begin
    const Root: Double = RootOf(Positive * Positive + ONE);
    Area := LogKernel(TWO * Positive + ONE / (Root + Positive));
  end
  else
  begin
    const Square: Double = Positive * Positive;
    const Root: Double = RootOf(ONE + Square);
    Area := Log1pKernel(Positive + Square / (ONE + Root));
  end;

  Result := WithSignOf(Area, Value);
end;

class function TJSStrictMath.AcoshKernel(const Value: Double): Double;
begin
  if IsNotANumber(Value) then
    Exit(Value);

  const High = HighWord(Value);
  const IsBelowOne = (High < ONE_HIGH);
  if IsBelowOne then
    Exit(NaN);

  const IsHuge = (High >= TWO_POW28_HIGH);
  if IsHuge then
  begin
    const IsInfinity = (High >= INFINITY_HIGH);
    if IsInfinity then
      Exit(Value);

    Result := LogKernel(Value) + LN2.Value;
    Exit;
  end;

  const IsOne = ((High = ONE_HIGH) and (LowWord(Value) = 0));
  if IsOne then
    Exit(0);

  const IsAboveTwo = (High > TWO_HIGH);
  if IsAboveTwo then
  begin
    const Root: Double = RootOf(Value * Value - ONE);

    Result := LogKernel(TWO * Value - ONE / (Value + Root));
    Exit;
  end;

  const Excess: Double = Value - ONE;
  const Root: Double = RootOf(TWO * Excess + Excess * Excess);

  Result := Log1pKernel(Excess + Root);
end;

class function TJSStrictMath.AtanhKernel(const Value: Double): Double;
begin
  if IsNotANumber(Value) then
    Exit(Value);

  const Size = HighWord(Value) and SIGN_MASK;
  const Positive: Double = Magnitude(Value);

  const IsOutsideDomain = (Positive > 1);
  if IsOutsideDomain then
    Exit(NaN);

  const IsOne = (Positive = 1);
  if IsOne then
  begin
    Result := WithSignOf(Infinity, Value);
    Exit;
  end;

  const IsTiny = (Size < TWO_POW_MINUS28_HIGH);
  if IsTiny then
    Exit(Value);

  var Area: Double;
  const IsBelowHalf = (Size < HALF_HIGH);
  if IsBelowHalf then
  begin
    const Doubled: Double = Positive + Positive;
    Area := HALF * Log1pKernel(Doubled + Doubled * Positive / (ONE - Positive));
  end
  else
  begin
    Area := HALF * Log1pKernel((Positive + Positive) / (ONE - Positive));
  end;

  Result := WithSignOf(Area, Value);
end;

class function TJSStrictMath.CbrtKernel(const Value: Double): Double;
begin
  const Size = HighWord(Value) and SIGN_MASK;
  const IsInfiniteOrNaN = (Size >= INFINITY_HIGH);
  const IsZero = ((Size or Integer(LowWord(Value))) = 0);
  if IsInfiniteOrNaN or IsZero then
    Exit(Value);

  const Positive: Double = Magnitude(Value);
  var Estimate: Double;

  const IsSubnormal = (Size < SMALLEST_NORMAL_HIGH);
  if IsSubnormal then
  begin
    const Raised: Double = TWO_POW54.Value * Positive;
    const RaisedThird = HighWord(Raised) div 3;
    Estimate := FromWords(RaisedThird + CBRT_SUBNORMAL_OFFSET, 0);
  end
  else
  begin
    Estimate := FromWords((Size div 3) + CBRT_NORMAL_OFFSET, 0);
  end;

  const Ratio: Double = Estimate * Estimate / Positive;
  const Blend: Double = CBRT_C.Value + Ratio * Estimate;
  Estimate := Estimate * (CBRT_G.Value + CBRT_F.Value / (Blend + CBRT_E.Value + CBRT_D.Value / Blend));
  const RaisedHigh = HighWord(Estimate) + 1;
  Estimate := FromWords(RaisedHigh, 0);

  const Square: Double = Estimate * Estimate;
  const Quotient: Double = Positive / Square;
  const Doubled: Double = Estimate + Estimate;
  const Step: Double = (Quotient - Estimate) / (Doubled + Quotient);
  const Root: Double = Estimate + Estimate * Step;

  Result := WithSignOf(Root, Value);
end;

class function TJSStrictMath.SqrtKernel(const Value: Double): Double;
begin
  Result := RootOf(Value);
end;

class function TJSStrictMath.BinaryExponent(const Value: Double): Integer;
begin
  const High = HighWord(Value) and SIGN_MASK;
  const IsSubnormal = (High < SMALLEST_NORMAL_HIGH);
  if IsSubnormal then
  begin
    const Raised: Double = Value * TWO_POW54.Value;
    const RaisedHigh = HighWord(Raised) and SIGN_MASK;

    Result := (RaisedHigh shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH - SCALED_EXPONENT_SHIFT;
    Exit;
  end;

  Result := (High shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
end;

class function TJSStrictMath.CreateTwoStepScale(const Exponent: Integer): TTwoStepScale;
begin
  const FirstStep = Exponent div 2;
  const SecondStep = Exponent - FirstStep;

  Result.First := PowerOfTwo(FirstStep);
  Result.Second := PowerOfTwo(SecondStep);
end;

class function TJSStrictMath.ExactSquare(const Value: Double): TExactProduct;
begin
  const Widened: Double = HALVES_SPLITTER * Value;
  const Excess: Double = Widened - Value;
  const UpperHalf: Double = Widened - Excess;
  const LowerHalf: Double = Value - UpperHalf;
  const Rounded: Double = Value * Value;
  const UpperError: Double = UpperHalf * UpperHalf - Rounded;
  const CrossTerm: Double = TWO * UpperHalf * LowerHalf;

  Result.Rounded := Rounded;
  Result.Remainder := (UpperError + CrossTerm) + LowerHalf * LowerHalf;
end;

// Largest is the largest magnitude in Values and is finite and above zero. The squares are summed with their
// rounding errors, and the root is corrected with what its own square leaves of that sum.
class function TJSStrictMath.HypotKernel(const Values: TArray<Double>; const Largest: Double): Double;
begin
  const Exponent = BinaryExponent(Largest);
  const Shrink = CreateTwoStepScale(-Exponent);
  const Grow = CreateTwoStepScale(Exponent);
  var Sum: Double := 0;
  var Tail: Double := 0;

  for var Value in Values do
  begin
    const Halfway: Double = Value * Shrink.First;
    const Scaled: Double = Halfway * Shrink.Second;
    const Square = ExactSquare(Scaled);
    const Total: Double = Sum + Square.Rounded;
    const Added: Double = Total - Sum;
    const Kept: Double = Total - Added;
    const Lost: Double = (Sum - Kept) + (Square.Rounded - Added);

    Tail := Tail + (Lost + Square.Remainder);
    Sum := Total;
  end;

  const Whole: Double = Sum + Tail;
  const WholeTail: Double = (Sum - Whole) + Tail;
  const Root: Double = RootOf(Whole);
  const RootSquare = ExactSquare(Root);
  const Residual: Double = ((Whole - RootSquare.Rounded) - RootSquare.Remainder) + WholeTail;
  const Corrected: Double = Root + Residual / (Root + Root);

  const GrownHalfway: Double = Corrected * Grow.First;

  Result := GrownHalfway * Grow.Second;
end;

class function TJSStrictMath.Sqrt(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(SqrtKernel, Value);
end;

class function TJSStrictMath.Hypot(const Values: TArray<Double>; const Largest: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(HypotKernel, Values, Largest);
end;

class function TJSStrictMath.Exp(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(ExpKernel, Value);
end;

class function TJSStrictMath.Log(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(LogKernel, Value);
end;

class function TJSStrictMath.Expm1(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(Expm1Kernel, Value);
end;

class function TJSStrictMath.Log1p(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(Log1pKernel, Value);
end;

class function TJSStrictMath.Log2(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(Log2Kernel, Value);
end;

class function TJSStrictMath.Log10(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(Log10Kernel, Value);
end;

class function TJSStrictMath.Sinh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(SinhKernel, Value);
end;

class function TJSStrictMath.Cosh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(CoshKernel, Value);
end;

class function TJSStrictMath.Tanh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(TanhKernel, Value);
end;

class function TJSStrictMath.Asinh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AsinhKernel, Value);
end;

class function TJSStrictMath.Acosh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AcoshKernel, Value);
end;

class function TJSStrictMath.Atanh(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AtanhKernel, Value);
end;

class function TJSStrictMath.Cbrt(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(CbrtKernel, Value);
end;

end.
