unit JS4D.StrictTrigonometry;

// Trigonometric functions computed in plain double precision, so that every platform returns the same bits.
//
// The algorithms and their coefficients follow fdlibm (k_sin.c, k_cos.c, s_sin.c, s_cos.c, s_tan.c, e_asin.c,
// e_acos.c, s_atan.c and e_atan2.c):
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
// and, for the tangent (k_tan.c):
//
// ====================================================
// Copyright 2004 Sun Microsystems, Inc.  All Rights Reserved.
//
// Permission to use, copy, modify, and distribute this
// software is freely granted, provided that this notice
// is preserved.
// ====================================================
//
// See JS4D.StrictMath for how double precision is enforced. One step differs from fdlibm: a quotient of the
// two arguments of Atan2 below the normal range is divided in the normal range and scaled down afterwards.
// A direct division rounds such a quotient once on Win64 and Linux64 but twice on Win32; this way it is
// rounded twice everywhere, so its last digit is the same on every platform and at most one unit off.

{$SCOPEDENUMS ON}
{$EXCESSPRECISION OFF}

interface

uses
  JS4D.Binary64,
  JS4D.PiOverTwoReduction;

type
  TJSStrictTrigonometry = class
  private
    const
      QUADRANT_MASK = 3;
      ONE_HIGH = $3FF00000;
      HALF_HIGH = $3FE00000;
      QUARTER_PI_HIGH = $3FE921FB;
      EXPONENT_STEP = $00100000;

      ZERO: Double = 0;
      HALF: Double = 0.5;
      ONE: Double = 1;
      ONE_AND_HALF: Double = 1.5;
      TWO: Double = 2;
      THREE: Double = 3;

      PI: TJSDoubleBits = (Bits: $400921FB54442D18);
      PI_LOW: TJSDoubleBits = (Bits: $3CA1A62633145C07);
      HALF_PI: TJSDoubleBits = (Bits: $3FF921FB54442D18);
      HALF_PI_LOW: TJSDoubleBits = (Bits: $3C91A62633145C07);
      QUARTER_PI: TJSDoubleBits = (Bits: $3FE921FB54442D18);
      QUARTER_PI_LOW: TJSDoubleBits = (Bits: $3C81A62633145C07);

      SIN_TINY_HIGH = $3E400000;
      SIN_S1: TJSDoubleBits = (Bits: $BFC5555555555549);
      SIN_S2: TJSDoubleBits = (Bits: $3F8111111110F8A6);
      SIN_S3: TJSDoubleBits = (Bits: $BF2A01A019C161D5);
      SIN_S4: TJSDoubleBits = (Bits: $3EC71DE357B1FE7D);
      SIN_S5: TJSDoubleBits = (Bits: $BE5AE5E68A2B9CEB);
      SIN_S6: TJSDoubleBits = (Bits: $3DE5D93A5ACFD57C);

      COS_TINY_HIGH = $3E400000;
      COS_SMALL_HIGH = $3FD33333;
      COS_LARGE_HIGH = $3FE90000;
      COS_QUARTER_STEP = $00200000;
      COS_LARGE_QUARTER: TJSDoubleBits = (Bits: $3FD2000000000000);
      COS_C1: TJSDoubleBits = (Bits: $3FA555555555554C);
      COS_C2: TJSDoubleBits = (Bits: $BF56C16C16C15177);
      COS_C3: TJSDoubleBits = (Bits: $3EFA01A019CB1590);
      COS_C4: TJSDoubleBits = (Bits: $BE927E4F809C52AD);
      COS_C5: TJSDoubleBits = (Bits: $3E21EE9EBDB4B1C4);
      COS_C6: TJSDoubleBits = (Bits: $BDA8FAE9BE8838D4);

      TAN_TINY_HIGH = $3E300000;
      TAN_NEAR_QUARTER_PI_HIGH = $3FE59428;
      TAN_T0: TJSDoubleBits = (Bits: $3FD5555555555563);
      TAN_T1: TJSDoubleBits = (Bits: $3FC111111110FE7A);
      TAN_T2: TJSDoubleBits = (Bits: $3FABA1BA1BB341FE);
      TAN_T3: TJSDoubleBits = (Bits: $3F9664F48406D637);
      TAN_T4: TJSDoubleBits = (Bits: $3F8226E3E96E8493);
      TAN_T5: TJSDoubleBits = (Bits: $3F6D6D22C9560328);
      TAN_T6: TJSDoubleBits = (Bits: $3F57DBC8FEE08315);
      TAN_T7: TJSDoubleBits = (Bits: $3F4344D8F2F26501);
      TAN_T8: TJSDoubleBits = (Bits: $3F3026F71A8D1068);
      TAN_T9: TJSDoubleBits = (Bits: $3F147E88A03792A6);
      TAN_T10: TJSDoubleBits = (Bits: $3F12B80F32F0A7E9);
      TAN_T11: TJSDoubleBits = (Bits: $BEF375CBDB605373);
      TAN_T12: TJSDoubleBits = (Bits: $3EFB2A7074BF7AD4);

      ASIN_TINY_HIGH = $3E400000;
      ASIN_NEAR_ONE_HIGH = $3FEF3333;
      ACOS_TINY_HIGH = $3C600000;
      ASIN_P0: TJSDoubleBits = (Bits: $3FC5555555555555);
      ASIN_P1: TJSDoubleBits = (Bits: $BFD4D61203EB6F7D);
      ASIN_P2: TJSDoubleBits = (Bits: $3FC9C1550E884455);
      ASIN_P3: TJSDoubleBits = (Bits: $BFA48228B5688F3B);
      ASIN_P4: TJSDoubleBits = (Bits: $3F49EFE07501B288);
      ASIN_P5: TJSDoubleBits = (Bits: $3F023DE10DFDF709);
      ASIN_Q1: TJSDoubleBits = (Bits: $C0033A271C8A2D4B);
      ASIN_Q2: TJSDoubleBits = (Bits: $40002AE59C598AC8);
      ASIN_Q3: TJSDoubleBits = (Bits: $BFE6066C1B8D0159);
      ASIN_Q4: TJSDoubleBits = (Bits: $3FB3B8C5B12E9282);

      ATAN_HUGE_HIGH = $44100000;
      ATAN_DIRECT_HIGH = $3FDC0000;
      ATAN_TINY_HIGH = $3E200000;
      ATAN_AROUND_HALF_HIGH = $3FE60000;
      ATAN_AROUND_ONE_HIGH = $3FF30000;
      ATAN_AROUND_ONE_AND_HALF_HIGH = $40038000;
      ATAN_LAST_REFERENCE = 3;
      ATAN_HIGH: array[0..ATAN_LAST_REFERENCE] of TJSDoubleBits = (
        (Bits: $3FDDAC670561BB4F), (Bits: $3FE921FB54442D18), (Bits: $3FEF730BD281F69B), (Bits: $3FF921FB54442D18));
      ATAN_LOW: array[0..ATAN_LAST_REFERENCE] of TJSDoubleBits = (
        (Bits: $3C7A2B7F222F65E2), (Bits: $3C81A62633145C07), (Bits: $3C7007887AF0CBBD), (Bits: $3C91A62633145C07));
      ATAN_T0: TJSDoubleBits = (Bits: $3FD555555555550D);
      ATAN_T1: TJSDoubleBits = (Bits: $BFC999999998EBC4);
      ATAN_T2: TJSDoubleBits = (Bits: $3FC24924920083FF);
      ATAN_T3: TJSDoubleBits = (Bits: $BFBC71C6FE231671);
      ATAN_T4: TJSDoubleBits = (Bits: $3FB745CDC54C206E);
      ATAN_T5: TJSDoubleBits = (Bits: $BFB3B0F2AF749A6D);
      ATAN_T6: TJSDoubleBits = (Bits: $3FB10D66A0D03D51);
      ATAN_T7: TJSDoubleBits = (Bits: $BFADDE2D52DEFD9A);
      ATAN_T8: TJSDoubleBits = (Bits: $3FA97B4B24760DEB);
      ATAN_T9: TJSDoubleBits = (Bits: $BFA2B4442C6A6C2F);
      ATAN_T10: TJSDoubleBits = (Bits: $3F90AD3AE322DA11);

      ATAN2_EXPONENT_GAP = 60 * EXPONENT_STEP;
      ATAN2_SCALE = 120;
      ATAN2_SMALL_QUOTIENT: TJSDoubleBits = (Bits: $0170000000000000);

    type
      TAtanArgument = record
        Reduced: Double;
        Reference: Integer;
        IsDirect: Boolean;
      end;

    class function SinOfReduced(const Head, Tail: Double; const HasTail: Boolean): Double; static;
    class function CosOfReduced(const Head, Tail: Double): Double; static;
    class function TanOfReduced(const Head, Tail: Double; const IsReciprocal: Boolean): Double; static;
    class function TanOfTiny(const Head, Tail: Double; const IsReciprocal: Boolean): Double; static;
    class function NegativeReciprocal(const Sum, Head, Rest: Double): Double; static;
    class function AsinRatio(const Square: Double): Double; static;
    class function ReduceForAtan(const Value: Double; const SizeHigh: Integer): TAtanArgument; static;
    class function QuotientSize(const Y, X: Double): Double; static;
    class function Atan2OfInfiniteX(const IsYInfinite, IsXNegative, IsYNegative: Boolean): Double; static;
    class function WithSign(const Size: Double; const IsNegative: Boolean): Double; static; inline;

    class function SinKernel(const Value: Double): Double; static;
    class function CosKernel(const Value: Double): Double; static;
    class function TanKernel(const Value: Double): Double; static;
    class function AsinKernel(const Value: Double): Double; static;
    class function AcosKernel(const Value: Double): Double; static;
    class function AtanKernel(const Value: Double): Double; static;
    class function Atan2Kernel(const Y, X: Double): Double; static;

  public
    class function Sin(const Value: Double): Double; static;
    class function Cos(const Value: Double): Double; static;
    class function Tan(const Value: Double): Double; static;
    class function Asin(const Value: Double): Double; static;
    class function Acos(const Value: Double): Double; static;
    class function Atan(const Value: Double): Double; static;
    class function Atan2(const Y, X: Double): Double; static;
  end;

implementation

uses
  JS4D.DoublePrecision,
  JS4D.DoubleWords,
  System.Math;

{ TJSStrictTrigonometry }

class function TJSStrictTrigonometry.Sin(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(SinKernel, Value);
end;

class function TJSStrictTrigonometry.Cos(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(CosKernel, Value);
end;

class function TJSStrictTrigonometry.Tan(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(TanKernel, Value);
end;

class function TJSStrictTrigonometry.Asin(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AsinKernel, Value);
end;

class function TJSStrictTrigonometry.Acos(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AcosKernel, Value);
end;

class function TJSStrictTrigonometry.Atan(const Value: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(AtanKernel, Value);
end;

class function TJSStrictTrigonometry.Atan2(const Y, X: Double): Double;
begin
  Result := TJSDoublePrecision.Evaluate(Atan2Kernel, Y, X);
end;

class function TJSStrictTrigonometry.SinKernel(const Value: Double): Double;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Value) and TJSDoubleWords.SIGN_MASK;

  const IsWithinQuarterPi = (SizeHigh <= QUARTER_PI_HIGH);
  if IsWithinQuarterPi then
  begin
    Result := SinOfReduced(Value, ZERO, False);
    Exit;
  end;

  const IsInfiniteOrNaN = (SizeHigh >= TJSDoubleWords.INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(NaN);

  const Angle = TJSPiOverTwoReduction.Reduce(Value);
  case Angle.Quadrant and QUADRANT_MASK of
    0 : Result := SinOfReduced(Angle.Head, Angle.Tail, True);
    1 : Result := CosOfReduced(Angle.Head, Angle.Tail);
    2 : Result := -SinOfReduced(Angle.Head, Angle.Tail, True);
  else
    Result := -CosOfReduced(Angle.Head, Angle.Tail);
  end;
end;

class function TJSStrictTrigonometry.CosKernel(const Value: Double): Double;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Value) and TJSDoubleWords.SIGN_MASK;

  const IsWithinQuarterPi = (SizeHigh <= QUARTER_PI_HIGH);
  if IsWithinQuarterPi then
  begin
    Result := CosOfReduced(Value, ZERO);
    Exit;
  end;

  const IsInfiniteOrNaN = (SizeHigh >= TJSDoubleWords.INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(NaN);

  const Angle = TJSPiOverTwoReduction.Reduce(Value);
  case Angle.Quadrant and QUADRANT_MASK of
    0 : Result := CosOfReduced(Angle.Head, Angle.Tail);
    1 : Result := -SinOfReduced(Angle.Head, Angle.Tail, True);
    2 : Result := -CosOfReduced(Angle.Head, Angle.Tail);
  else
    Result := SinOfReduced(Angle.Head, Angle.Tail, True);
  end;
end;

class function TJSStrictTrigonometry.TanKernel(const Value: Double): Double;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Value) and TJSDoubleWords.SIGN_MASK;

  const IsWithinQuarterPi = (SizeHigh <= QUARTER_PI_HIGH);
  if IsWithinQuarterPi then
  begin
    Result := TanOfReduced(Value, ZERO, False);
    Exit;
  end;

  const IsInfiniteOrNaN = (SizeHigh >= TJSDoubleWords.INFINITY_HIGH);
  if IsInfiniteOrNaN then
    Exit(NaN);

  const Angle = TJSPiOverTwoReduction.Reduce(Value);
  const IsOddQuadrant = Odd(Angle.Quadrant);

  Result := TanOfReduced(Angle.Head, Angle.Tail, IsOddQuadrant);
end;

class function TJSStrictTrigonometry.SinOfReduced(const Head, Tail: Double; const HasTail: Boolean): Double;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Head) and TJSDoubleWords.SIGN_MASK;
  const IsTiny = (SizeHigh < SIN_TINY_HIGH);
  if IsTiny then
    Exit(Head);

  const Square: Double = Head * Head;
  const Cube: Double = Square * Head;
  const HighTerms: Double = SIN_S4.Value + Square * (SIN_S5.Value + Square * SIN_S6.Value);
  const Series: Double = SIN_S2.Value + Square * (SIN_S3.Value + Square * HighTerms);

  if HasTail then
    Result := Head - ((Square * (HALF * Tail - Cube * Series) - Tail) - Cube * SIN_S1.Value)
  else
    Result := Head + Cube * (SIN_S1.Value + Square * Series);
end;

class function TJSStrictTrigonometry.CosOfReduced(const Head, Tail: Double): Double;
begin
  const SizeHigh = TJSDoubleWords.HighWord(Head) and TJSDoubleWords.SIGN_MASK;
  const IsTiny = (SizeHigh < COS_TINY_HIGH);
  if IsTiny then
    Exit(ONE);

  const Square: Double = Head * Head;
  const HighTerms: Double = COS_C4.Value + Square * (COS_C5.Value + Square * COS_C6.Value);
  const MiddleTerms: Double = COS_C2.Value + Square * (COS_C3.Value + Square * HighTerms);
  const Series: Double = Square * (COS_C1.Value + Square * MiddleTerms);
  const Correction: Double = Square * Series - Head * Tail;

  const IsSmall = (SizeHigh < COS_SMALL_HIGH);
  if IsSmall then
  begin
    Result := ONE - (HALF * Square - Correction);
    Exit;
  end;

  // A quarter of the argument, taken exactly from its exponent, keeps one minus half the square from
  // losing digits.
  var Quarter: Double := COS_LARGE_QUARTER.Value;
  const IsBelowLargeQuarter = (SizeHigh <= COS_LARGE_HIGH);
  if IsBelowLargeQuarter then
    Quarter := TJSDoubleWords.FromWords(SizeHigh - COS_QUARTER_STEP, 0);

  const HalfSquare: Double = HALF * Square - Quarter;
  const Base: Double = ONE - Quarter;

  Result := Base - (HalfSquare - Correction);
end;

// The tangent of Head + Tail or, with IsReciprocal, minus one over it.
class function TJSStrictTrigonometry.TanOfReduced(const Head, Tail: Double; const IsReciprocal: Boolean): Double;
begin
  const High = TJSDoubleWords.HighWord(Head);
  const SizeHigh = High and TJSDoubleWords.SIGN_MASK;
  const IsNegative = (High < 0);

  const IsTiny = (SizeHigh < TAN_TINY_HIGH);
  if IsTiny then
  begin
    Result := TanOfTiny(Head, Tail, IsReciprocal);
    Exit;
  end;

  var Angle: Double := Head;
  var AngleTail: Double := Tail;
  const IsNearQuarterPi = (SizeHigh >= TAN_NEAR_QUARTER_PI_HIGH);
  if IsNearQuarterPi then
  begin
    if IsNegative then
    begin
      Angle := -Angle;
      AngleTail := -AngleTail;
    end;

    const Upper: Double = QUARTER_PI.Value - Angle;
    const Lower: Double = QUARTER_PI_LOW.Value - AngleTail;

    Angle := Upper + Lower;
    AngleTail := ZERO;
  end;

  const Square: Double = Angle * Angle;
  const Fourth: Double = Square * Square;
  const HighOddTerms: Double = TAN_T7.Value + Fourth * (TAN_T9.Value + Fourth * TAN_T11.Value);
  const OddTerms: Double = TAN_T1.Value + Fourth * (TAN_T3.Value + Fourth * (TAN_T5.Value + Fourth * HighOddTerms));
  const HighEvenTerms: Double = TAN_T8.Value + Fourth * (TAN_T10.Value + Fourth * TAN_T12.Value);
  const MiddleEvenTerms: Double = TAN_T4.Value + Fourth * (TAN_T6.Value + Fourth * HighEvenTerms);
  const EvenTerms: Double = Square * (TAN_T2.Value + Fourth * MiddleEvenTerms);
  const Cube: Double = Square * Angle;
  const TailTerms: Double = AngleTail + Square * (Cube * (OddTerms + EvenTerms) + AngleTail);
  const Rest: Double = TailTerms + TAN_T0.Value * Cube;
  const Sum: Double = Angle + Rest;

  if IsNearQuarterPi then
  begin
    var Target: Double := ONE;
    if IsReciprocal then
      Target := -ONE;

    const Ratio: Double = Sum * Sum / (Sum + Target);
    const Size: Double = Target - TWO * (Angle - (Ratio - Rest));

    Result := WithSign(Size, IsNegative);
    Exit;
  end;

  if IsReciprocal then
    Result := NegativeReciprocal(Sum, Angle, Rest)
  else
    Result := Sum;
end;

class function TJSStrictTrigonometry.TanOfTiny(const Head, Tail: Double; const IsReciprocal: Boolean): Double;
begin
  if not IsReciprocal then
    Exit(Head);

  const IsZero = (Head = ZERO);
  if IsZero then
    Exit(Infinity);

  const Sum: Double = Head + Tail;

  Result := NegativeReciprocal(Sum, Head, Tail);
end;

// Minus one over Sum, where Sum is Head + Rest rounded; the rounding error of Sum is taken into account.
class function TJSStrictTrigonometry.NegativeReciprocal(const Sum, Head, Rest: Double): Double;
begin
  const SumHigh: Double = TJSDoubleWords.WithoutLowWord(Sum);
  const SumLow: Double = Rest - (SumHigh - Head);
  const Reciprocal: Double = -ONE / Sum;
  const ReciprocalHigh: Double = TJSDoubleWords.WithoutLowWord(Reciprocal);
  const Error: Double = ONE + ReciprocalHigh * SumHigh;

  Result := ReciprocalHigh + Reciprocal * (Error + ReciprocalHigh * SumLow);
end;

class function TJSStrictTrigonometry.AsinRatio(const Square: Double): Double;
begin
  const HighNumerator: Double = ASIN_P3.Value + Square * (ASIN_P4.Value + Square * ASIN_P5.Value);
  const MiddleNumerator: Double = ASIN_P1.Value + Square * (ASIN_P2.Value + Square * HighNumerator);
  const Numerator: Double = Square * (ASIN_P0.Value + Square * MiddleNumerator);
  const HighDenominator: Double = ASIN_Q2.Value + Square * (ASIN_Q3.Value + Square * ASIN_Q4.Value);
  const Denominator: Double = ONE + Square * (ASIN_Q1.Value + Square * HighDenominator);

  Result := Numerator / Denominator;
end;

class function TJSStrictTrigonometry.AsinKernel(const Value: Double): Double;
begin
  const High = TJSDoubleWords.HighWord(Value);
  const SizeHigh = High and TJSDoubleWords.SIGN_MASK;

  const IsOneOrMore = (SizeHigh >= ONE_HIGH);
  if IsOneOrMore then
  begin
    const IsOne = ((SizeHigh = ONE_HIGH) and (TJSDoubleWords.LowWord(Value) = 0));
    if not IsOne then
      Exit(NaN);

    Result := Value * HALF_PI.Value + Value * HALF_PI_LOW.Value;
    Exit;
  end;

  const IsBelowHalf = (SizeHigh < HALF_HIGH);
  if IsBelowHalf then
  begin
    const IsTiny = (SizeHigh < ASIN_TINY_HIGH);
    if IsTiny then
      Exit(Value);

    const Square: Double = Value * Value;
    const Ratio: Double = AsinRatio(Square);

    Result := Value + Value * Ratio;
    Exit;
  end;

  const Distance: Double = ONE - Abs(Value);
  const HalfDistance: Double = Distance * HALF;
  const Ratio: Double = AsinRatio(HalfDistance);
  const Root: Double = TJSDoubleWords.RootOf(HalfDistance);

  var Size: Double;
  const IsNearOne = (SizeHigh >= ASIN_NEAR_ONE_HIGH);
  if IsNearOne then
  begin
    Size := HALF_PI.Value - (TWO * (Root + Root * Ratio) - HALF_PI_LOW.Value);
  end
  else
  begin
    const RootHigh: Double = TJSDoubleWords.WithoutLowWord(Root);
    const RootLow: Double = (HalfDistance - RootHigh * RootHigh) / (Root + RootHigh);
    const Lower: Double = TWO * Root * Ratio - (HALF_PI_LOW.Value - TWO * RootLow);
    const Upper: Double = QUARTER_PI.Value - TWO * RootHigh;

    Size := QUARTER_PI.Value - (Lower - Upper);
  end;

  const IsNegative = (High < 0);

  Result := WithSign(Size, IsNegative);
end;

class function TJSStrictTrigonometry.AcosKernel(const Value: Double): Double;
begin
  const High = TJSDoubleWords.HighWord(Value);
  const SizeHigh = High and TJSDoubleWords.SIGN_MASK;
  const IsNegative = (High < 0);

  const IsOneOrMore = (SizeHigh >= ONE_HIGH);
  if IsOneOrMore then
  begin
    const IsOne = ((SizeHigh = ONE_HIGH) and (TJSDoubleWords.LowWord(Value) = 0));
    if not IsOne then
      Exit(NaN);

    if IsNegative then
      Result := PI.Value + TWO * HALF_PI_LOW.Value
    else
      Result := ZERO;
    Exit;
  end;

  const IsBelowHalf = (SizeHigh < HALF_HIGH);
  if IsBelowHalf then
  begin
    const IsTiny = (SizeHigh <= ACOS_TINY_HIGH);
    if IsTiny then
    begin
      Result := HALF_PI.Value + HALF_PI_LOW.Value;
      Exit;
    end;

    const Square: Double = Value * Value;
    const Ratio: Double = AsinRatio(Square);

    Result := HALF_PI.Value - (Value - (HALF_PI_LOW.Value - Value * Ratio));
    Exit;
  end;

  if IsNegative then
  begin
    const HalfDistance: Double = (ONE + Value) * HALF;
    const Ratio: Double = AsinRatio(HalfDistance);
    const Root: Double = TJSDoubleWords.RootOf(HalfDistance);
    const Correction: Double = Ratio * Root - HALF_PI_LOW.Value;

    Result := PI.Value - TWO * (Root + Correction);
    Exit;
  end;

  const HalfDistance: Double = (ONE - Value) * HALF;
  const Root: Double = TJSDoubleWords.RootOf(HalfDistance);
  const RootHigh: Double = TJSDoubleWords.WithoutLowWord(Root);
  const RootLow: Double = (HalfDistance - RootHigh * RootHigh) / (Root + RootHigh);
  const Ratio: Double = AsinRatio(HalfDistance);
  const Correction: Double = Ratio * Root + RootLow;

  Result := TWO * (RootHigh + Correction);
end;

class function TJSStrictTrigonometry.AtanKernel(const Value: Double): Double;
begin
  const High = TJSDoubleWords.HighWord(Value);
  const SizeHigh = High and TJSDoubleWords.SIGN_MASK;
  const IsNegative = (High < 0);

  const IsHuge = (SizeHigh >= ATAN_HUGE_HIGH);
  if IsHuge then
  begin
    if TJSDoubleWords.IsNotANumber(Value) then
      Exit(NaN);

    const HalfTurn: Double = ATAN_HIGH[ATAN_LAST_REFERENCE].Value + ATAN_LOW[ATAN_LAST_REFERENCE].Value;

    Result := WithSign(HalfTurn, IsNegative);
    Exit;
  end;

  const IsTiny = (SizeHigh < ATAN_TINY_HIGH);
  if IsTiny then
    Exit(Value);

  const Argument = ReduceForAtan(Value, SizeHigh);
  const Reduced: Double = Argument.Reduced;
  const Square: Double = Reduced * Reduced;
  const Fourth: Double = Square * Square;
  const HighOddTerms: Double = ATAN_T6.Value + Fourth * (ATAN_T8.Value + Fourth * ATAN_T10.Value);
  const MiddleOddTerms: Double = ATAN_T2.Value + Fourth * (ATAN_T4.Value + Fourth * HighOddTerms);
  const OddTerms: Double = Square * (ATAN_T0.Value + Fourth * MiddleOddTerms);
  const HighEvenTerms: Double = ATAN_T5.Value + Fourth * (ATAN_T7.Value + Fourth * ATAN_T9.Value);
  const EvenTerms: Double = Fourth * (ATAN_T1.Value + Fourth * (ATAN_T3.Value + Fourth * HighEvenTerms));
  const Series: Double = Reduced * (OddTerms + EvenTerms);

  if Argument.IsDirect then
  begin
    Result := Reduced - Series;
    Exit;
  end;

  const ReferenceHigh: Double = ATAN_HIGH[Argument.Reference].Value;
  const ReferenceLow: Double = ATAN_LOW[Argument.Reference].Value;
  const Size: Double = ReferenceHigh - ((Series - ReferenceLow) - Reduced);

  Result := WithSign(Size, IsNegative);
end;

// Moves the argument next to the arctangent of 0.5, 1, 1.5 or infinity, whichever is nearest; a small argument
// stays as it is.
class function TJSStrictTrigonometry.ReduceForAtan(const Value: Double; const SizeHigh: Integer): TAtanArgument;
begin
  Result.Reference := 0;
  Result.IsDirect := (SizeHigh < ATAN_DIRECT_HIGH);
  if Result.IsDirect then
  begin
    Result.Reduced := Value;
    Exit;
  end;

  const Size: Double = Abs(Value);
  const IsAroundHalf = (SizeHigh < ATAN_AROUND_HALF_HIGH);
  const IsAroundOne = (SizeHigh < ATAN_AROUND_ONE_HIGH);
  const IsAroundOneAndHalf = (SizeHigh < ATAN_AROUND_ONE_AND_HALF_HIGH);
  if IsAroundHalf then
  begin
    Result.Reference := 0;
    Result.Reduced := (TWO * Size - ONE) / (TWO + Size);
  end
  else if IsAroundOne then
  begin
    Result.Reference := 1;
    Result.Reduced := (Size - ONE) / (Size + ONE);
  end
  else if IsAroundOneAndHalf then
  begin
    Result.Reference := 2;
    Result.Reduced := (Size - ONE_AND_HALF) / (ONE + ONE_AND_HALF * Size);
  end
  else
  begin
    Result.Reference := ATAN_LAST_REFERENCE;
    Result.Reduced := -ONE / Size;
  end;
end;

class function TJSStrictTrigonometry.Atan2Kernel(const Y, X: Double): Double;
begin
  const HasNaN = (TJSDoubleWords.IsNotANumber(X) or TJSDoubleWords.IsNotANumber(Y));
  if HasNaN then
    Exit(NaN);

  const XHigh = TJSDoubleWords.HighWord(X);
  const YHigh = TJSDoubleWords.HighWord(Y);
  const XSizeHigh = XHigh and TJSDoubleWords.SIGN_MASK;
  const YSizeHigh = YHigh and TJSDoubleWords.SIGN_MASK;
  const XLow = TJSDoubleWords.LowWord(X);
  const YLow = TJSDoubleWords.LowWord(Y);
  const IsXNegative = (XHigh < 0);
  const IsYNegative = (YHigh < 0);

  const IsXOne = ((XHigh = ONE_HIGH) and (XLow = 0));
  if IsXOne then
  begin
    Result := AtanKernel(Y);
    Exit;
  end;

  const IsYZero = ((YSizeHigh = 0) and (YLow = 0));
  if IsYZero and (not IsXNegative) then
    Exit(Y);

  if IsYZero then
  begin
    Result := WithSign(PI.Value, IsYNegative);
    Exit;
  end;

  const IsXZero = ((XSizeHigh = 0) and (XLow = 0));
  const IsYInfinite = (YSizeHigh = TJSDoubleWords.INFINITY_HIGH);
  const IsXInfinite = (XSizeHigh = TJSDoubleWords.INFINITY_HIGH);
  if IsXInfinite then
  begin
    Result := Atan2OfInfiniteX(IsYInfinite, IsXNegative, IsYNegative);
    Exit;
  end;

  const IsQuarterTurn = (IsXZero or IsYInfinite);
  if IsQuarterTurn then
  begin
    Result := WithSign(HALF_PI.Value, IsYNegative);
    Exit;
  end;

  const ExponentGap = YSizeHigh - XSizeHigh;
  const IsYFarLarger = (ExponentGap >= ATAN2_EXPONENT_GAP + EXPONENT_STEP);
  const IsYFarSmaller = (ExponentGap < -ATAN2_EXPONENT_GAP);
  var Angle: Double;
  if IsYFarLarger then
  begin
    Angle := HALF_PI.Value + HALF * PI_LOW.Value;
  end
  else if IsYFarSmaller and IsXNegative then
  begin
    Angle := ZERO;
  end
  else
  begin
    const Quotient: Double = QuotientSize(Y, X);

    Angle := AtanKernel(Quotient);
  end;

  if IsXNegative and IsYNegative then
    Result := (Angle - PI_LOW.Value) - PI.Value
  else if IsXNegative then
    Result := PI.Value - (Angle - PI_LOW.Value)
  else
    Result := WithSign(Angle, IsYNegative);
end;

class function TJSStrictTrigonometry.Atan2OfInfiniteX(const IsYInfinite, IsXNegative, IsYNegative: Boolean): Double;
begin
  var Size: Double := ZERO;
  if IsYInfinite and IsXNegative then
    Size := THREE * QUARTER_PI.Value
  else if IsYInfinite then
    Size := QUARTER_PI.Value
  else if IsXNegative then
    Size := PI.Value;

  Result := WithSign(Size, IsYNegative);
end;

// The size of Y / X. A quotient below the normal range is divided in the normal range and scaled down with
// one multiplication, so that it is rounded the same way on every platform.
class function TJSStrictTrigonometry.QuotientSize(const Y, X: Double): Double;
begin
  const Direct: Double = Abs(Y / X);

  const IsSafelyNormal = (Direct >= ATAN2_SMALL_QUOTIENT.Value);
  if IsSafelyNormal then
    Exit(Direct);

  const ScaledY: Double = TJSDoubleWords.ScaleByPowerOfTwo(Y, ATAN2_SCALE);
  const Scaled: Double = Abs(ScaledY / X);

  Result := TJSDoubleWords.ScaleByPowerOfTwo(Scaled, -ATAN2_SCALE);
end;

class function TJSStrictTrigonometry.WithSign(const Size: Double; const IsNegative: Boolean): Double;
begin
  if IsNegative then
    Result := -Size
  else
    Result := Size;
end;

end.
