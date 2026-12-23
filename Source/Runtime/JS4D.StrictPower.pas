unit JS4D.StrictPower;

// The power function computed in plain double precision, so that every platform returns the same bits.
//
// The algorithm and its coefficients follow e_pow.c of fdlibm:
//
// ====================================================
// Copyright (C) 2004 by Sun Microsystems, Inc. All rights reserved.
//
// Permission to use, copy, modify, and distribute this
// software is freely granted, provided that this notice
// is preserved.
// ====================================================
//
// See JS4D.StrictMath for how double precision is enforced. Three steps differ from fdlibm:
// - An exponent of -1 or 2 only takes the shortcut of one division or multiplication when the result is in the
//   normal range, because such an operation rounds a result below it twice on Win32.
// - A base next to one with an exponent above 2^31 goes through the same logarithm as every other base. The
//   short series fdlibm uses there drops a digit of a base just below one, which the huge exponent magnifies
//   to hundreds of units in the last place.
// - Overflow, underflow and an undefined result are returned as such instead of being computed.

{$SCOPEDENUMS ON}
{$EXCESSPRECISION OFF}

interface

uses
  JS4D.Binary64;

type
  TJSStrictPower = class
  private
    const
      ONE_HIGH = $3FF00000;
      HALF_HIGH = $3FE00000;
      TWO_HIGH = $40000000;
      BELOW_ONE_HIGH = $3FEFFFFF;
      EXPONENT_SHIFT = 20;
      EXPONENT_BIAS_HIGH = 1023;
      MANTISSA_HIGH_MASK = $000FFFFF;
      MANTISSA_HIGH_BITS = 20;
      MANTISSA_BITS = 52;
      IMPLIED_BIT = $00100000;
      SMALLEST_NORMAL_HIGH = $00100000;
      SUBNORMAL_SHIFT = 53;
      ALWAYS_EVEN_HIGH = $43400000;
      LARGE_EXPONENT_HIGH = $41E00000;
      HUGE_EXPONENT_HIGH = $43F00000;
      NORMAL_RECIPROCAL_HIGH = $7FD00000;
      NORMAL_SQUARE_HIGH = $20100000;
      FINITE_SQUARE_HIGH = $5FE00000;
      SQRT_THREE_HALVES_MANTISSA = $3988E;
      SQRT_THREE_MANTISSA = $BB67A;
      SPLIT_BASE_HIGH = $20000000;
      SPLIT_ROUNDING = $00080000;
      SPLIT_INTERVAL_SHIFT = 18;
      OVERFLOW_HIGH = $40900000;
      UNDERFLOW_SIZE_HIGH = $4090CC00;
      UNDERFLOW_HIGH = $C090CC00;

      ZERO: Double = 0;
      ONE: Double = 1;
      ONE_AND_HALF: Double = 1.5;
      TWO: Double = 2;
      THREE: Double = 3;

      TWO_POW53: TJSDoubleBits = (Bits: $4340000000000000);
      LOG2_OF_INTERVAL_HIGH: TJSDoubleBits = (Bits: $3FE2B80340000000);
      LOG2_OF_INTERVAL_LOW: TJSDoubleBits = (Bits: $3E4CFDEB43CFD006);
      LOG_L1: TJSDoubleBits = (Bits: $3FE3333333333303);
      LOG_L2: TJSDoubleBits = (Bits: $3FDB6DB6DB6FABFF);
      LOG_L3: TJSDoubleBits = (Bits: $3FD55555518F264D);
      LOG_L4: TJSDoubleBits = (Bits: $3FD17460A91D4101);
      LOG_L5: TJSDoubleBits = (Bits: $3FCD864A93C9DB65);
      LOG_L6: TJSDoubleBits = (Bits: $3FCA7E284A454EEF);
      EXP_P1: TJSDoubleBits = (Bits: $3FC555555555553E);
      EXP_P2: TJSDoubleBits = (Bits: $BF66C16C16BEBD93);
      EXP_P3: TJSDoubleBits = (Bits: $3F11566AAF25DE2C);
      EXP_P4: TJSDoubleBits = (Bits: $BEBBBD41C5D26BF1);
      EXP_P5: TJSDoubleBits = (Bits: $3E66376972BEA4D0);
      LN2: TJSDoubleBits = (Bits: $3FE62E42FEFA39EF);
      LN2_HIGH: TJSDoubleBits = (Bits: $3FE62E4300000000);
      LN2_LOW: TJSDoubleBits = (Bits: $BE205C610CA86C39);
      OVERFLOW_MARGIN: TJSDoubleBits = (Bits: $3C971547652B82FE);
      TWO_THIRDS_OF_INV_LN2: TJSDoubleBits = (Bits: $3FEEC709DC3A03FD);
      TWO_THIRDS_OF_INV_LN2_HIGH: TJSDoubleBits = (Bits: $3FEEC709E0000000);
      TWO_THIRDS_OF_INV_LN2_LOW: TJSDoubleBits = (Bits: $BE3E2FE0145B01F5);

    type
      TWholeness = (Fraction, OddWhole, EvenWhole);

      // A value as a head with an empty low word plus a tail, together holding more digits than one Double.
      TSplitValue = record
        Head: Double;
        Tail: Double;
      end;

      TScaledExponent = record
        Whole: Integer;
        Head: Double;
      end;

    class function WholenessOf(const Exponent: Double): TWholeness; static;
    class function PowerOfInfiniteExponent(const BaseSizeHigh: Integer; const BaseLow: Cardinal;
                                           const IsExponentNegative: Boolean): Double; static;
    class function PowerOfSpecialBase(const Size: Double; const IsBaseNegative, IsExponentNegative: Boolean;
                                      const Wholeness: TWholeness): Double; static;
    class function PowerOfHugeExponent(const BaseSizeHigh: Integer; const IsExponentNegative: Boolean): Double; static;
    class function Log2Of(const Size: Double): TSplitValue; static;
    class function SplitWholePart(const ProductHigh: Integer; const Head: Double): TScaledExponent; static;
    class function TwoToThePower(const Head, Tail: Double): Double; static;
    class function PowerKernel(const Base, Exponent: Double): Double; static;

  public
    class function Power(const Base, Exponent: Double): Double; static;
  end;

implementation

uses
  JS4D.DoublePrecision,
  JS4D.DoubleWords,
  System.Math;

{ TJSStrictPower }

class function TJSStrictPower.Power(const Base, Exponent: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(PowerKernel, Base, Exponent);
end;

class function TJSStrictPower.PowerKernel(const Base, Exponent: Double): Double;
begin
  const BaseHigh = TJSDoubleWords.HighWord(Base);
  const BaseLow = TJSDoubleWords.LowWord(Base);
  const ExponentHigh = TJSDoubleWords.HighWord(Exponent);
  const ExponentLow = TJSDoubleWords.LowWord(Exponent);
  const BaseSizeHigh = BaseHigh and TJSDoubleWords.SIGN_MASK;
  const ExponentSizeHigh = ExponentHigh and TJSDoubleWords.SIGN_MASK;
  const IsBaseNegative = (BaseHigh < 0);
  const IsExponentNegative = (ExponentHigh < 0);

  const IsZeroExponent = ((ExponentSizeHigh = 0) and (ExponentLow = 0));
  if IsZeroExponent then
    Exit(ONE);

  const HasNaN = (TJSDoubleWords.IsNotANumber(Base) or TJSDoubleWords.IsNotANumber(Exponent));
  if HasNaN then
    Exit(NaN);

  var Wholeness := TWholeness.Fraction;
  if IsBaseNegative then
    Wholeness := WholenessOf(Exponent);

  const HasShortExponent = (ExponentLow = 0);
  const IsInfiniteExponent = (HasShortExponent and (ExponentSizeHigh = TJSDoubleWords.INFINITY_HIGH));
  if IsInfiniteExponent then
  begin
    Result := PowerOfInfiniteExponent(BaseSizeHigh, BaseLow, IsExponentNegative);
    Exit;
  end;

  const IsOne = (HasShortExponent and (ExponentHigh = ONE_HIGH));
  if IsOne then
    Exit(Base);

  // One division or multiplication is rounded correctly, but only a result in the normal range is rounded
  // the same way on every platform; for any other base the general path below takes over.
  const IsMinusOne = (HasShortExponent and (ExponentSizeHigh = ONE_HIGH) and IsExponentNegative);
  const HasNormalReciprocal = ((BaseSizeHigh >= SMALLEST_NORMAL_HIGH) and (BaseSizeHigh < NORMAL_RECIPROCAL_HIGH));
  if IsMinusOne and HasNormalReciprocal then
  begin
    Result := ONE / Base;
    Exit;
  end;

  const IsTwo = (HasShortExponent and (ExponentHigh = TWO_HIGH));
  const HasNormalSquare = ((BaseSizeHigh >= NORMAL_SQUARE_HIGH) and (BaseSizeHigh < FINITE_SQUARE_HIGH));
  if IsTwo and HasNormalSquare then
  begin
    Result := Base * Base;
    Exit;
  end;

  const IsHalf = (HasShortExponent and (ExponentHigh = HALF_HIGH));
  if IsHalf and (not IsBaseNegative) then
  begin
    Result := TJSDoubleWords.RootOf(Base);
    Exit;
  end;

  const Size: Double = Abs(Base);
  const IsZeroInfiniteOrOne = ((BaseSizeHigh = TJSDoubleWords.INFINITY_HIGH) or (BaseSizeHigh = 0) or
                               (BaseSizeHigh = ONE_HIGH));
  const IsSpecialBase = ((BaseLow = 0) and IsZeroInfiniteOrOne);
  if IsSpecialBase then
  begin
    Result := PowerOfSpecialBase(Size, IsBaseNegative, IsExponentNegative, Wholeness);
    Exit;
  end;

  const IsUndefined = (IsBaseNegative and (Wholeness = TWholeness.Fraction));
  if IsUndefined then
    Exit(NaN);

  const IsResultNegative = (IsBaseNegative and (Wholeness = TWholeness.OddWhole));

  const IsLargeExponent = (ExponentSizeHigh > LARGE_EXPONENT_HIGH);
  const IsBaseNextToOne = ((BaseSizeHigh >= BELOW_ONE_HIGH) and (BaseSizeHigh <= ONE_HIGH));
  const IsHugeExponent = (ExponentSizeHigh > HUGE_EXPONENT_HIGH);
  const IsOutOfRange = (IsLargeExponent and (IsHugeExponent or (not IsBaseNextToOne)));
  if IsOutOfRange then
  begin
    const Limit: Double = PowerOfHugeExponent(BaseSizeHigh, IsExponentNegative);

    if IsResultNegative then
      Result := -Limit
    else
      Result := Limit;
    Exit;
  end;

  const Logarithm = Log2Of(Size);
  const ExponentHead: Double = TJSDoubleWords.WithoutLowWord(Exponent);
  const ProductTail: Double = (Exponent - ExponentHead) * Logarithm.Head + Exponent * Logarithm.Tail;
  const ProductHead: Double = ExponentHead * Logarithm.Head;
  const Magnitude: Double = TwoToThePower(ProductHead, ProductTail);

  if IsResultNegative then
    Result := -Magnitude
  else
    Result := Magnitude;
end;

class function TJSStrictPower.WholenessOf(const Exponent: Double): TWholeness;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Exponent) and TJSDoubleWords.SIGN_MASK;
  const Low = TJSDoubleWords.LowWord(Exponent);

  const IsAlwaysEven = (SizeHigh >= ALWAYS_EVEN_HIGH);
  if IsAlwaysEven then
    Exit(TWholeness.EvenWhole);

  const IsBelowOne = (SizeHigh < ONE_HIGH);
  if IsBelowOne then
    Exit(TWholeness.Fraction);

  const BinaryExponent = (SizeHigh shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const ReachesLowWord = (BinaryExponent > MANTISSA_HIGH_BITS);
  if ReachesLowWord then
  begin
    const FractionBits = MANTISSA_BITS - BinaryExponent;
    const WholeBits = Low shr FractionBits;
    const HasFraction = ((WholeBits shl FractionBits) <> Low);
    if HasFraction then
      Exit(TWholeness.Fraction);

    if Odd(WholeBits) then
      Exit(TWholeness.OddWhole);

    Exit(TWholeness.EvenWhole);
  end;

  const HasLowBits = (Low <> 0);
  if HasLowBits then
    Exit(TWholeness.Fraction);

  const FractionBits = MANTISSA_HIGH_BITS - BinaryExponent;
  const WholeBits = SizeHigh shr FractionBits;
  const HasFraction = ((WholeBits shl FractionBits) <> SizeHigh);
  if HasFraction then
    Exit(TWholeness.Fraction);

  if Odd(WholeBits) then
    Result := TWholeness.OddWhole
  else
    Result := TWholeness.EvenWhole;
end;

class function TJSStrictPower.PowerOfInfiniteExponent(const BaseSizeHigh: Integer; const BaseLow: Cardinal;
                                                      const IsExponentNegative: Boolean): Double;
begin
  const IsUnitBase = ((BaseSizeHigh = ONE_HIGH) and (BaseLow = 0));
  if IsUnitBase then
    Exit(NaN);

  const IsBaseAboveOne = (BaseSizeHigh >= ONE_HIGH);
  const Grows = (IsBaseAboveOne <> IsExponentNegative);
  if Grows then
    Result := Infinity
  else
    Result := ZERO;
end;

// The power of a base of zero, infinity or one of either sign.
class function TJSStrictPower.PowerOfSpecialBase(const Size: Double; const IsBaseNegative, IsExponentNegative: Boolean;
                                                 const Wholeness: TWholeness): Double;
begin
  const IsUnit = (Size = ONE);
  const IsUndefined = (IsBaseNegative and IsUnit and (Wholeness = TWholeness.Fraction));
  if IsUndefined then
    Exit(NaN);

  const IsZero = (Size = ZERO);
  var Magnitude: Double := Size;
  if IsExponentNegative and IsZero then
    Magnitude := Infinity
  else if IsExponentNegative and (not IsUnit) then
    Magnitude := ZERO;

  const IsResultNegative = (IsBaseNegative and (Wholeness = TWholeness.OddWhole));
  if IsResultNegative then
    Result := -Magnitude
  else
    Result := Magnitude;
end;

// An exponent this large takes any base that is not next to one to infinity or to zero.
class function TJSStrictPower.PowerOfHugeExponent(const BaseSizeHigh: Integer; const IsExponentNegative: Boolean): Double;
begin
  const IsBaseBelowOne = (BaseSizeHigh < ONE_HIGH);
  const Grows = (IsBaseBelowOne = IsExponentNegative);
  if Grows then
    Result := Infinity
  else
    Result := ZERO;
end;

class function TJSStrictPower.Log2Of(const Size: Double): TSplitValue;
begin
  var Scaled: Double := Size;
  var High := TJSDoubleWords.HighWord(Scaled);
  var Exponent := 0;

  const IsBelowNormal = (High < SMALLEST_NORMAL_HIGH);
  if IsBelowNormal then
  begin
    Scaled := Scaled * TWO_POW53.Value;
    Exponent := -SUBNORMAL_SHIFT;
    High := TJSDoubleWords.HighWord(Scaled);
  end;

  Exponent := Exponent + (High shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const Mantissa = High and MANTISSA_HIGH_MASK;
  High := Mantissa or ONE_HIGH;

  // The mantissa is compared with 1 below the square root of 3/2, with 1.5 up to the square root of 3, and
  // above that with 1 again after halving it.
  var Interval := 0;
  var Center: Double := ONE;
  var IntervalLogHigh: Double := ZERO;
  var IntervalLogLow: Double := ZERO;
  const IsNearOne = (Mantissa <= SQRT_THREE_HALVES_MANTISSA);
  const IsNearOneAndHalf = (Mantissa < SQRT_THREE_MANTISSA);
  if IsNearOne then
  begin
    Interval := 0;
  end
  else if IsNearOneAndHalf then
  begin
    Interval := 1;
    Center := ONE_AND_HALF;
    IntervalLogHigh := LOG2_OF_INTERVAL_HIGH.Value;
    IntervalLogLow := LOG2_OF_INTERVAL_LOW.Value;
  end
  else
  begin
    Inc(Exponent);
    High := High - IMPLIED_BIT;
  end;
  Scaled := TJSDoubleWords.WithHighWord(Scaled, High);

  const Difference: Double = Scaled - Center;
  const Reciprocal: Double = ONE / (Scaled + Center);
  const Ratio: Double = Difference * Reciprocal;
  const RatioHead: Double = TJSDoubleWords.WithoutLowWord(Ratio);
  const SumHigh = ((High shr 1) or SPLIT_BASE_HIGH) + SPLIT_ROUNDING + (Interval shl SPLIT_INTERVAL_SHIFT);
  const SumHead: Double = TJSDoubleWords.FromWords(SumHigh, 0);
  const SumTail: Double = Scaled - (SumHead - Center);
  const RatioTail: Double = Reciprocal * ((Difference - RatioHead * SumHead) - RatioHead * SumTail);

  const Square: Double = Ratio * Ratio;
  const HighTerms: Double = LOG_L4.Value + Square * (LOG_L5.Value + Square * LOG_L6.Value);
  const Polynomial: Double = LOG_L1.Value + Square * (LOG_L2.Value + Square * (LOG_L3.Value + Square * HighTerms));
  const Series: Double = Square * Square * Polynomial + RatioTail * (RatioHead + Ratio);
  const HeadSquare: Double = RatioHead * RatioHead;
  const FactorSum: Double = THREE + HeadSquare + Series;
  const FactorHead: Double = TJSDoubleWords.WithoutLowWord(FactorSum);
  const FactorTail: Double = Series - ((FactorHead - THREE) - HeadSquare);

  const Upper: Double = RatioHead * FactorHead;
  const Lower: Double = RatioTail * FactorHead + FactorTail * Ratio;
  const LogSum: Double = Upper + Lower;
  const LogHead: Double = TJSDoubleWords.WithoutLowWord(LogSum);
  const LogTail: Double = Lower - (LogHead - Upper);

  const ScaledHead: Double = TWO_THIRDS_OF_INV_LN2_HIGH.Value * LogHead;
  const ScaledTail: Double = TWO_THIRDS_OF_INV_LN2_LOW.Value * LogHead + LogTail * TWO_THIRDS_OF_INV_LN2.Value +
                             IntervalLogLow;
  const Count: Double = Exponent;
  const Total: Double = ((ScaledHead + ScaledTail) + IntervalLogHigh) + Count;

  Result.Head := TJSDoubleWords.WithoutLowWord(Total);
  Result.Tail := ScaledTail - (((Result.Head - Count) - IntervalLogHigh) - ScaledHead);
end;

// Two to the power Head + Tail, where the sum is the exponent times the base-two logarithm of the base.
class function TJSStrictPower.TwoToThePower(const Head, Tail: Double): Double;
begin
  const Product: Double = Tail + Head;
  const ProductHigh = TJSDoubleWords.HighWord(Product);
  const ProductLow = TJSDoubleWords.LowWord(Product);
  const ProductSizeHigh = ProductHigh and TJSDoubleWords.SIGN_MASK;

  const IsAtOverflow = (ProductHigh >= OVERFLOW_HIGH);
  if IsAtOverflow then
  begin
    const IsAboveLimit = ((ProductHigh > OVERFLOW_HIGH) or (ProductLow <> 0));
    const RoundsAboveLimit = (Tail + OVERFLOW_MARGIN.Value > Product - Head);
    if IsAboveLimit or RoundsAboveLimit then
      Exit(Infinity);
  end;

  const IsAtUnderflow = ((ProductHigh < 0) and (ProductSizeHigh >= UNDERFLOW_SIZE_HIGH));
  if IsAtUnderflow then
  begin
    const IsBelowLimit = ((Cardinal(ProductHigh) <> UNDERFLOW_HIGH) or (ProductLow <> 0));
    const RoundsBelowLimit = (Tail <= Product - Head);
    if IsBelowLimit or RoundsBelowLimit then
      Exit(ZERO);
  end;

  const Split = SplitWholePart(ProductHigh, Head);
  const Sum: Double = Tail + Split.Head;
  const SumHead: Double = TJSDoubleWords.WithoutLowWord(Sum);
  const Upper: Double = SumHead * LN2_HIGH.Value;
  const Lower: Double = (Tail - (SumHead - Split.Head)) * LN2.Value + SumHead * LN2_LOW.Value;
  const Reduced: Double = Upper + Lower;
  const Lost: Double = Lower - (Reduced - Upper);

  const Square: Double = Reduced * Reduced;
  const HighTerms: Double = EXP_P3.Value + Square * (EXP_P4.Value + Square * EXP_P5.Value);
  const Correction: Double = Reduced - Square * (EXP_P1.Value + Square * (EXP_P2.Value + Square * HighTerms));
  const Excess: Double = (Reduced * Correction) / (Correction - TWO) - (Lost + Reduced * Lost);
  const Fraction: Double = ONE - (Excess - Reduced);

  const ScaledHigh = TJSDoubleWords.HighWord(Fraction) + (Split.Whole shl EXPONENT_SHIFT);
  const IsBelowNormal = (ScaledHigh < SMALLEST_NORMAL_HIGH);
  if IsBelowNormal then
    Result := TJSDoubleWords.ScaleByPowerOfTwo(Fraction, Split.Whole)
  else
    Result := TJSDoubleWords.WithHighWord(Fraction, ScaledHigh);
end;

// Takes the nearest whole number off a product above one half; the whole number scales the result afterwards.
class function TJSStrictPower.SplitWholePart(const ProductHigh: Integer; const Head: Double): TScaledExponent;
begin
  Result.Whole := 0;
  Result.Head := Head;

  const SizeHigh = ProductHigh and TJSDoubleWords.SIGN_MASK;
  const IsAtMostHalf = (SizeHigh <= HALF_HIGH);
  if IsAtMostHalf then
    Exit;

  const Exponent = (SizeHigh shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const Rounded = ProductHigh + (IMPLIED_BIT shr (Exponent + 1));
  const RoundedExponent = ((Rounded and TJSDoubleWords.SIGN_MASK) shr EXPONENT_SHIFT) - EXPONENT_BIAS_HIGH;
  const WholeHigh = Rounded and (not (MANTISSA_HIGH_MASK shr RoundedExponent));
  const WholeValue: Double = TJSDoubleWords.FromWords(WholeHigh, 0);
  const Mantissa = (Rounded and MANTISSA_HIGH_MASK) or IMPLIED_BIT;
  const Whole = Mantissa shr (MANTISSA_HIGH_BITS - RoundedExponent);

  const IsNegative = (ProductHigh < 0);
  if IsNegative then
    Result.Whole := -Whole
  else
    Result.Whole := Whole;
  Result.Head := Head - WholeValue;
end;

end.
