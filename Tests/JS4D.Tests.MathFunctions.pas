unit JS4D.Tests.MathFunctions;

{$SCOPEDENUMS ON}

interface

uses
  System.Math,
  DUnitX.TestFramework,
  JS4D.Tests.Support;

type
  [TestFixture]
  TMathFunctionsTests = class(TJSEngineTestCase)
  private
    type
      TStrictFunction = function(const Value: Double): Double;
      TStrictComputation = reference to function: Double;

      TNamedFunction = record
        Name: string;
        Compute: TStrictFunction;
      end;

    const
      // The exceptions that stay masked where a program enables floating-point exceptions.
      QUIET_EXCEPTIONS = [exPrecision, exUnderflow, exDenormalized];

    class function GetStrictFunction(const Name: string): TStrictFunction; static;
    class function ComputeWithExceptionsEnabled(const Compute: TStrictComputation): Double; static;
    class function ApplyWithExceptionsEnabled(const Name: string; const Argument: Double): Double; static;

  public
    [Test]
    [TestCase('CeilNegativeZero', '1 / Math.ceil(-0)#-Infinity', '#')]
    [TestCase('CeilSmallNegative', '1 / Math.ceil(-0.5)#-Infinity', '#')]
    [TestCase('CeilPositiveZero', '1 / Math.ceil(0)#Infinity', '#')]
    [TestCase('FloorNegativeZero', '1 / Math.floor(-0)#-Infinity', '#')]
    [TestCase('FloorSmallPositive', '1 / Math.floor(0.5)#Infinity', '#')]
    [TestCase('RoundNegativeZero', '1 / Math.round(-0)#-Infinity', '#')]
    [TestCase('RoundSmallNegative', '1 / Math.round(-0.4)#-Infinity', '#')]
    [TestCase('RoundNegativeHalf', '1 / Math.round(-0.5)#-Infinity', '#')]
    [TestCase('TruncSmallNegative', '1 / Math.trunc(-0.9)#-Infinity', '#')]
    [TestCase('SignNegativeZero', '1 / Math.sign(-0)#-Infinity', '#')]
    [TestCase('SinNegativeZero', '1 / Math.sin(-0)#-Infinity', '#')]
    [TestCase('TanNegativeZero', '1 / Math.tan(-0)#-Infinity', '#')]
    [TestCase('MaxNegativeThenPositiveZero', '1 / Math.max(-0, 0)#Infinity', '#')]
    [TestCase('MaxPositiveThenNegativeZero', '1 / Math.max(0, -0)#Infinity', '#')]
    [TestCase('MaxOfNegativeZeros', '1 / Math.max(-0, -0)#-Infinity', '#')]
    [TestCase('MinPositiveThenNegativeZero', '1 / Math.min(0, -0)#-Infinity', '#')]
    [TestCase('MinNegativeThenPositiveZero', '1 / Math.min(-0, 0)#-Infinity', '#')]
    [TestCase('MinOfPositiveZeros', '1 / Math.min(0, 0)#Infinity', '#')]
    [TestCase('PowNegativeZeroOddExponent', '1 / Math.pow(-0, 3)#-Infinity', '#')]
    [TestCase('PowNegativeZeroEvenExponent', '1 / Math.pow(-0, 2)#Infinity', '#')]
    [TestCase('PowNegativeZeroNegativeOddExponent', 'Math.pow(-0, -3)#-Infinity', '#')]
    [TestCase('PowPositiveZeroNegativeExponent', 'Math.pow(0, -1)#Infinity', '#')]
    [TestCase('RemainderNegativeDividend', '1 / (-1 % 1)#-Infinity', '#')]
    [TestCase('RemainderNegativeBoth', '1 / (-1 % -1)#-Infinity', '#')]
    [TestCase('RemainderPositiveDividend', '1 / (1 % -1)#Infinity', '#')]
    [TestCase('RemainderNegativeZeroDividend', '1 / (-0 % 5)#-Infinity', '#')]
    [TestCase('FloorBeyondInt32', 'Math.floor(1e20)#100000000000000000000', '#')]
    [TestCase('FloorNegativeFraction', 'Math.floor(-1.5)#-2', '#')]
    [TestCase('FloorBeyondInt64', 'Math.floor(-3e19)#-30000000000000000000', '#')]
    [TestCase('CeilBeyondInt32', 'Math.ceil(5000000000.5)#5000000001', '#')]
    [TestCase('CeilNegativeFraction', 'Math.ceil(-1.5)#-1', '#')]
    [TestCase('RoundTieGoesUp', 'Math.round(2.5)#3', '#')]
    [TestCase('RoundNegativeTieGoesUp', 'Math.round(-2.5)#-2', '#')]
    [TestCase('RoundJustBelowHalf', 'Math.round(0.49999999999999994)#0', '#')]
    [TestCase('RoundBeyondInt32', 'Math.round(1e15 + 0.5)#1000000000000001', '#')]
    [TestCase('RoundInfinity', 'Math.round(-Infinity)#-Infinity', '#')]
    [TestCase('RoundNaN', 'Math.round(NaN)#NaN', '#')]
    [TestCase('PowOneToInfinity', 'Math.pow(1, Infinity)#NaN', '#')]
    [TestCase('PowTwoToInfinity', 'Math.pow(2, Infinity)#Infinity', '#')]
    [TestCase('PowHalfToInfinity', 'Math.pow(0.5, Infinity)#0', '#')]
    [TestCase('PowHalfToNegativeInfinity', 'Math.pow(0.5, -Infinity)#Infinity', '#')]
    [TestCase('PowNaNToZero', 'Math.pow(NaN, 0)#1', '#')]
    [TestCase('PowToNaN', 'Math.pow(2, NaN)#NaN', '#')]
    [TestCase('PowIntegers', 'Math.pow(2, 10)#1024', '#')]
    [TestCase('SinInfinity', 'Math.sin(Infinity)#NaN', '#')]
    [TestCase('TanInfinity', 'Math.tan(-Infinity)#NaN', '#')]
    [TestCase('MaxOfValues', 'Math.max(1, 3, 2)#3', '#')]
    [TestCase('MinOfValues', 'Math.min(3, 1, 2)#1', '#')]
    [TestCase('MaxWithNaN', 'Math.max(1, NaN, 2)#NaN', '#')]
    [TestCase('MinWithLeadingNaN', 'Math.min(NaN, 1)#NaN', '#')]
    [TestCase('LogPositiveZero', 'Math.log(0)#-Infinity', '#')]
    [TestCase('LogNegativeZero', 'Math.log(-0)#-Infinity', '#')]
    [TestCase('LogNegative', 'Math.log(-1)#NaN', '#')]
    [TestCase('LogNaN', 'Math.log(NaN)#NaN', '#')]
    [TestCase('LogOne', 'Math.log(1)#0', '#')]
    [TestCase('SinhNegativeOverflow', 'Math.sinh(-711)#-Infinity', '#')]
    [TestCase('SinhPositiveOverflow', 'Math.sinh(711)#Infinity', '#')]
    [TestCase('SinhNegative', 'Math.sinh(-1)#-1.1752011936438014', '#')]
    [TestCase('SinhPositive', 'Math.sinh(1)#1.1752011936438014', '#')]
    [TestCase('SinhAtLargestExponent', 'Math.sinh(709.782712893384)#8.988465674311366e+307', '#')]
    [TestCase('SinhBelowOverflowIsFinite', 'isFinite(Math.sinh(710)) && Math.sinh(710) > 1e308#true', '#')]
    [TestCase('SinhNegativeBelowOverflowIsFinite', 'isFinite(Math.sinh(-710)) && Math.sinh(-710) < -1e308#true', '#')]
    [TestCase('Expm1Large', 'Math.expm1(700)#1.0142320547350045e+304', '#')]
    [TestCase('Expm1AtLargestExponent', 'Math.expm1(709.782712893384)#1.7976931348622732e+308', '#')]
    [TestCase('Log1pOfHugeValue', 'Math.log1p(1e308)#709.1962086421661', '#')]
    [TestCase('TanhNegative', 'Math.tanh(-1)#-0.7615941559557649', '#')]
    [TestCase('TanhNegativeSaturated', 'Math.tanh(-100)#-1', '#')]
    [TestCase('AsinhNegative', 'Math.asinh(-1)#-0.881373587019543', '#')]
    [TestCase('CbrtNegative', 'Math.cbrt(-8)#-2', '#')]
    [TestCase('SinhOfHalf', 'Math.sinh(0.5)#0.5210953054937474', '#')]
    [TestCase('SinhOfTen', 'Math.sinh(10)#11013.232874703393', '#')]
    [TestCase('SinhOfNegativeZero', '1 / Math.sinh(-0)#-Infinity', '#')]
    [TestCase('CoshOfHalf', 'Math.cosh(0.5)#1.1276259652063807', '#')]
    [TestCase('CoshOfTwo', 'Math.cosh(2)#3.7621956910836314', '#')]
    [TestCase('CoshOfNegativeTwo', 'Math.cosh(-2)#3.7621956910836314', '#')]
    [TestCase('CoshOfNegativeInfinity', 'Math.cosh(-Infinity)#Infinity', '#')]
    [TestCase('TanhOfHalf', 'Math.tanh(0.5)#0.46211715726000974', '#')]
    [TestCase('TanhOfTwo', 'Math.tanh(2)#0.9640275800758169', '#')]
    [TestCase('TanhOfNegativeZero', '1 / Math.tanh(-0)#-Infinity', '#')]
    [TestCase('Expm1OfSmallValue', 'Math.expm1(1e-10)#1.00000000005e-10', '#')]
    [TestCase('Expm1OfMinusOne', 'Math.expm1(-1)#-0.6321205588285577', '#')]
    [TestCase('Expm1OfTen', 'Math.expm1(10)#22025.465794806718', '#')]
    [TestCase('Expm1OfNegativeInfinity', 'Math.expm1(-Infinity)#-1', '#')]
    [TestCase('Expm1OfNegativeZero', '1 / Math.expm1(-0)#-Infinity', '#')]
    [TestCase('Log1pOfSmallValue', 'Math.log1p(1e-10)#9.999999999500001e-11', '#')]
    [TestCase('Log1pOfOne', 'Math.log1p(1)#0.6931471805599453', '#')]
    [TestCase('Log1pOfMinusHalf', 'Math.log1p(-0.5)#-0.6931471805599453', '#')]
    [TestCase('Log1pOfMinusOne', 'Math.log1p(-1)#-Infinity', '#')]
    [TestCase('Log1pBelowMinusOne', 'Math.log1p(-2)#NaN', '#')]
    [TestCase('Log1pOfNegativeZero', '1 / Math.log1p(-0)#-Infinity', '#')]
    [TestCase('AsinhOfTen', 'Math.asinh(10)#2.99822295029797', '#')]
    [TestCase('AsinhOfHundred', 'Math.asinh(100)#5.298342365610589', '#')]
    [TestCase('AsinhOfNegativeZero', '1 / Math.asinh(-0)#-Infinity', '#')]
    [TestCase('AcoshOfOne', 'Math.acosh(1)#0', '#')]
    [TestCase('AcoshOfOneAndAHalf', 'Math.acosh(1.5)#0.9624236501192069', '#')]
    [TestCase('AcoshOfTen', 'Math.acosh(10)#2.993222846126381', '#')]
    [TestCase('AcoshBelowOne', 'Math.acosh(0.5)#NaN', '#')]
    [TestCase('AtanhOfTenth', 'Math.atanh(0.1)#0.10033534773107558', '#')]
    [TestCase('AtanhJustBelowOne', 'Math.atanh(0.9999999999999999)#18.714973875118524', '#')]
    [TestCase('AtanhJustAboveMinusOne', 'Math.atanh(-0.9999999999999999)#-18.714973875118524', '#')]
    [TestCase('AtanhOfOne', 'Math.atanh(1)#Infinity', '#')]
    [TestCase('AtanhOfMinusOne', 'Math.atanh(-1)#-Infinity', '#')]
    [TestCase('AtanhAboveOne', 'Math.atanh(2)#NaN', '#')]
    [TestCase('AtanhOfNegativeZero', '1 / Math.atanh(-0)#-Infinity', '#')]
    [TestCase('CbrtOfCube', 'Math.cbrt(27)#3', '#')]
    [TestCase('CbrtOfThousand', 'Math.cbrt(1000)#10', '#')]
    [TestCase('CbrtOfTwo', 'Math.cbrt(2)#1.2599210498948732', '#')]
    [TestCase('CbrtOfTenth', 'Math.cbrt(0.1)#0.4641588833612779', '#')]
    [TestCase('CbrtOfNegativeZero', '1 / Math.cbrt(-0)#-Infinity', '#')]
    [TestCase('Log2OfTen', 'Math.log2(10)#3.321928094887362', '#')]
    [TestCase('Log2OfHalf', 'Math.log2(0.5)#-1', '#')]
    [TestCase('Log2OfOneAndAHalf', 'Math.log2(1.5)#0.5849625007211562', '#')]
    [TestCase('Log10OfTwo', 'Math.log10(2)#0.3010299956639812', '#')]
    [TestCase('Log10OfTenth', 'Math.log10(0.1)#-1', '#')]
    [TestCase('Log10OfLargePowerOfTen', 'Math.log10(1e22)#22', '#')]
    [TestCase('ExpOfOneIsE', 'Math.exp(1) === Math.E#true', '#')]
    [TestCase('ExpOfMinusOne', 'Math.exp(-1)#0.36787944117144233', '#')]
    [TestCase('ExpOfTen', 'Math.exp(10)#22026.465794806718', '#')]
    [TestCase('ExpOfHundred', 'Math.exp(100)#2.6881171418161356e+43', '#')]
    [TestCase('ExpOverflow', 'Math.exp(710)#Infinity', '#')]
    [TestCase('ExpUnderflow', 'Math.exp(-746)#0', '#')]
    [TestCase('ExpOfNegativeInfinity', 'Math.exp(-Infinity)#0', '#')]
    [TestCase('LogOfTen', 'Math.log(10)#2.302585092994046', '#')]
    [TestCase('LogOfTenth', 'Math.log(0.1)#-2.3025850929940455', '#')]
    [TestCase('LogOfTwo', 'Math.log(2) === Math.LN2#true', '#')]
    [TestCase('LogOfInfinity', 'Math.log(Infinity)#Infinity', '#')]
    [TestCase('SqrtOfTwo', 'Math.sqrt(2) === Math.SQRT2#true', '#')]
    [TestCase('SqrtJustBelowOne', 'Math.sqrt(0.9999999999999999)#0.9999999999999999', '#')]
    [TestCase('SqrtOfNegative', 'Math.sqrt(-1)#NaN', '#')]
    [TestCase('SqrtOfNegativeZero', '1 / Math.sqrt(-0)#-Infinity', '#')]
    [TestCase('HypotOfThreeAndFour', 'Math.hypot(3, 4)#5', '#')]
    [TestCase('HypotOfThreeValues', 'Math.hypot(1, 2, 2)#3', '#')]
    [TestCase('HypotOfOneValue', 'Math.hypot(-7)#7', '#')]
    [TestCase('HypotOfEqualValues', 'Math.hypot(1, 1) === Math.SQRT2#true', '#')]
    [TestCase('HypotOfHugeValues', 'Math.hypot(3 * 1.0715086071862673e+301, 4 * 1.0715086071862673e+301) === 5 * 1.0715086071862673e+301#true', '#')]
    [TestCase('HypotOfSubnormalValues', 'Math.hypot(3 * 8e-323, 4 * 8e-323) === 5 * 8e-323#true', '#')]
    [TestCase('HypotOverflow', 'Math.hypot(1.5e308, 1.5e308)#Infinity', '#')]
    [TestCase('FroundNegativeOverflow', 'Math.fround(-3.5e38)#-Infinity', '#')]
    [TestCase('FroundPositiveOverflow', 'Math.fround(3.5e38)#Infinity', '#')]
    [TestCase('Log2OfPowerOfTwo', 'Math.log2(8)#3', '#')]
    [TestCase('Log2OfZero', 'Math.log2(0)#-Infinity', '#')]
    [TestCase('Log2OfNegative', 'Math.log2(-1)#NaN', '#')]
    [TestCase('Log10OfPowerOfTen', 'Math.log10(1000)#3', '#')]
    [TestCase('Log10OfInfinity', 'Math.log10(Infinity)#Infinity', '#')]
    [TestCase('HypotScalesLargeValues', 'Math.hypot(3e200, 4e200) > 4.99e200 && Math.hypot(3e200, 4e200) < 5.01e200#true', '#')]
    [TestCase('MathFunctionLengths', '[Math.abs.length, Math.atan2.length, Math.hypot.length, Math.imul.length, Math.max.length, Math.random.length, Math.clz32.length].join()#1,2,2,2,2,0,1', '#')]
    [TestCase('StringIsLessThan', '"a" < "b"#true', '#')]
    [TestCase('StringIsNotLessThanOrEqualWhenGreater', '"b" <= "a"#false', '#')]
    [TestCase('NaNIsNotLessThanOrEqual', 'NaN <= 1#false', '#')]
    [TestCase('NegativeShiftRightKeepsSign', '-8 >> 1#-4', '#')]
    [TestCase('NegativeUnsignedShiftRight', '-1 >>> 28#15', '#')]
    [TestCase('LeftShiftWrapsToNegative', '1 << 31#-2147483648', '#')]
    [TestCase('PowNegativeInfinityFraction', 'Math.pow(-Infinity, 0.5)#Infinity', '#')]
    [TestCase('PowNegativeInfinityOddPower', 'Math.pow(-Infinity, 3)#-Infinity', '#')]
    [TestCase('PowNegativeInfinityEvenPower', 'Math.pow(-Infinity, 2)#Infinity', '#')]
    [TestCase('PowNegativeInfinityNegativeFraction', '1 / Math.pow(-Infinity, -0.5)#Infinity', '#')]
    [TestCase('PowNegativeInfinityNegativeOddPower', '1 / Math.pow(-Infinity, -3)#-Infinity', '#')]
    [TestCase('PowPositiveInfinityNegativePower', 'Math.pow(Infinity, -2)#0', '#')]
    [TestCase('MaxConvertsEveryArgumentAfterNaN', '(function () { var c = 0; Math.max(NaN, { valueOf: function () { c++; return 1; } }); return c; })()#1', '#')]
    [TestCase('MinConvertsEveryArgumentAfterNaN', '(function () { var c = 0; Math.min(NaN, { valueOf: function () { c++; return 1; } }); return c; })()#1', '#')]
    [TestCase('FloorUsesValueOf', 'Math.floor({ valueOf: function () { return 3.7; } })#3', '#')]
    [TestCase('SqrtUsesValueOf', 'Math.sqrt({ valueOf: function () { return 16; } })#4', '#')]
    [TestCase('AbsWithoutArguments', 'Math.abs()#NaN', '#')]
    [TestCase('PowWithoutExponent', 'Math.pow(2)#NaN', '#')]
    [TestCase('RandomIsInUnitInterval', '(function () { var r = Math.random(); return r >= 0 && r < 1; })()#true', '#')]
    [TestCase('RandomChangesBetweenCalls', 'Math.random() !== Math.random()#true', '#')]
    [TestCase('FromCharCodeOfNaN', 'String.fromCharCode(NaN).charCodeAt(0)#0', '#')]
    [TestCase('FromCharCodeWrapsAround', 'String.fromCharCode(65601).charCodeAt(0)#65', '#')]
    [TestCase('FromCodePointSurrogate', 'String.fromCodePoint(0xD800).charCodeAt(0)#55296', '#')]
    [TestCase('FromCodePointSupplementary', 'String.fromCodePoint(0x1F600).length#2', '#')]
    [TestCase('ArrayLengthOfInfinity', '(function () { try { new Array(Infinity); return "no error"; } catch (e) { return e instanceof RangeError; } })()#true', '#')]
    [TestCase('SinOfOne', 'Math.sin(1)#0.8414709848078965', '#')]
    [TestCase('SinOfHalf', 'Math.sin(0.5)#0.479425538604203', '#')]
    [TestCase('SinOfHundred', 'Math.sin(100)#-0.5063656411097588', '#')]
    [TestCase('SinOfPi', 'Math.sin(Math.PI)#1.2246467991473532e-16', '#')]
    [TestCase('SinOfHalfPi', 'Math.sin(Math.PI / 2)#1', '#')]
    [TestCase('SinOfLargeValue', 'Math.sin(1e22)#-0.8522008497671888', '#')]
    [TestCase('SinOfLargestValue', 'Math.sin(Number.MAX_VALUE)#0.004961954789184062', '#')]
    [TestCase('SinOfNegativeLargeValue', 'Math.sin(-1e22)#0.8522008497671888', '#')]
    [TestCase('SinOfSmallValue', 'Math.sin(1e-10)#1e-10', '#')]
    [TestCase('SinOfNaN', 'Math.sin(NaN)#NaN', '#')]
    [TestCase('CosOfOne', 'Math.cos(1)#0.5403023058681398', '#')]
    [TestCase('CosOfHalf', 'Math.cos(0.5)#0.8775825618903728', '#')]
    [TestCase('CosOfHundred', 'Math.cos(100)#0.8623188722876839', '#')]
    [TestCase('CosOfPi', 'Math.cos(Math.PI)#-1', '#')]
    [TestCase('CosOfHalfPi', 'Math.cos(Math.PI / 2)#6.123233995736766e-17', '#')]
    [TestCase('CosOfLargeValue', 'Math.cos(1e22)#0.523214785395139', '#')]
    [TestCase('CosOfLargestValue', 'Math.cos(Number.MAX_VALUE)#-0.9999876894265599', '#')]
    [TestCase('CosOfNegativeValue', 'Math.cos(-1)#0.5403023058681398', '#')]
    [TestCase('CosOfZero', 'Math.cos(0)#1', '#')]
    [TestCase('CosOfInfinity', 'Math.cos(Infinity)#NaN', '#')]
    [TestCase('TanOfOne', 'Math.tan(1)#1.5574077246549023', '#')]
    [TestCase('TanOfHalf', 'Math.tan(0.5)#0.5463024898437905', '#')]
    [TestCase('TanOfHundred', 'Math.tan(100)#-0.5872139151569291', '#')]
    [TestCase('TanOfPi', 'Math.tan(Math.PI)#-1.2246467991473532e-16', '#')]
    [TestCase('TanOfHalfPi', 'Math.tan(Math.PI / 2)#16331239353195370', '#')]
    [TestCase('TanOfQuarterPi', 'Math.tan(Math.PI / 4)#0.9999999999999999', '#')]
    [TestCase('TanOfLargeValue', 'Math.tan(1e22)#-1.628778225606899', '#')]
    [TestCase('TanOfLargestValue', 'Math.tan(Number.MAX_VALUE)#-0.004962015874444895', '#')]
    [TestCase('TanOfNegativeValue', 'Math.tan(-1)#-1.5574077246549023', '#')]
    [TestCase('AsinOfHalf', 'Math.asin(0.5)#0.5235987755982989', '#')]
    [TestCase('AsinOfOne', 'Math.asin(1)#1.5707963267948966', '#')]
    [TestCase('AsinOfMinusOne', 'Math.asin(-1)#-1.5707963267948966', '#')]
    [TestCase('AsinNearOne', 'Math.asin(0.99)#1.4292568534704693', '#')]
    [TestCase('AsinOfNegative', 'Math.asin(-0.75)#-0.848062078981481', '#')]
    [TestCase('AsinAboveOne', 'Math.asin(1.0000000000000002)#NaN', '#')]
    [TestCase('AsinOfNegativeZero', '1 / Math.asin(-0)#-Infinity', '#')]
    [TestCase('AcosOfHalf', 'Math.acos(0.5)#1.0471975511965979', '#')]
    [TestCase('AcosOfOne', 'Math.acos(1)#0', '#')]
    [TestCase('AcosOfMinusOne', 'Math.acos(-1) === Math.PI#true', '#')]
    [TestCase('AcosOfZero', 'Math.acos(0)#1.5707963267948966', '#')]
    [TestCase('AcosOfNegative', 'Math.acos(-0.75)#2.4188584057763776', '#')]
    [TestCase('AcosNearOne', 'Math.acos(0.99)#0.1415394733244273', '#')]
    [TestCase('AcosBelowMinusOne', 'Math.acos(-1.0000000000000002)#NaN', '#')]
    [TestCase('AtanOfOne', 'Math.atan(1)#0.7853981633974483', '#')]
    [TestCase('AtanOfHalf', 'Math.atan(0.5)#0.4636476090008061', '#')]
    [TestCase('AtanOfTwo', 'Math.atan(2)#1.1071487177940904', '#')]
    [TestCase('AtanOfTen', 'Math.atan(10)#1.4711276743037347', '#')]
    [TestCase('AtanOfNegative', 'Math.atan(-1.5)#-0.982793723247329', '#')]
    [TestCase('AtanOfInfinity', 'Math.atan(Infinity)#1.5707963267948966', '#')]
    [TestCase('AtanOfNegativeInfinity', 'Math.atan(-Infinity)#-1.5707963267948966', '#')]
    [TestCase('AtanOfHugeValue', 'Math.atan(1e300)#1.5707963267948966', '#')]
    [TestCase('AtanOfNegativeZero', '1 / Math.atan(-0)#-Infinity', '#')]
    [TestCase('AtanOfNaN', 'Math.atan(NaN)#NaN', '#')]
    [TestCase('Atan2OfEqualValues', 'Math.atan2(1, 1)#0.7853981633974483', '#')]
    [TestCase('Atan2InSecondQuadrant', 'Math.atan2(1, -1)#2.356194490192345', '#')]
    [TestCase('Atan2InThirdQuadrant', 'Math.atan2(-1, -1)#-2.356194490192345', '#')]
    [TestCase('Atan2InFourthQuadrant', 'Math.atan2(-3, 4)#-0.6435011087932844', '#')]
    [TestCase('Atan2OfOneAndTwo', 'Math.atan2(1, 2)#0.4636476090008061', '#')]
    [TestCase('Atan2OfZeroAndNegative', 'Math.atan2(0, -1) === Math.PI#true', '#')]
    [TestCase('Atan2OfNegativeZeroAndNegative', 'Math.atan2(-0, -1) === -Math.PI#true', '#')]
    [TestCase('Atan2OfZeroAndNegativeZero', 'Math.atan2(0, -0) === Math.PI#true', '#')]
    [TestCase('Atan2OfNegativeZeroAndZero', '1 / Math.atan2(-0, 0)#-Infinity', '#')]
    [TestCase('Atan2OfZeros', '1 / Math.atan2(0, 0)#Infinity', '#')]
    [TestCase('Atan2OfPositiveAndZero', 'Math.atan2(1, 0)#1.5707963267948966', '#')]
    [TestCase('Atan2OfNegativeAndZero', 'Math.atan2(-1, -0)#-1.5707963267948966', '#')]
    [TestCase('Atan2OfInfinities', 'Math.atan2(Infinity, Infinity)#0.7853981633974483', '#')]
    [TestCase('Atan2OfInfinityAndNegativeInfinity', 'Math.atan2(Infinity, -Infinity)#2.356194490192345', '#')]
    [TestCase('Atan2OfInfinityAndFinite', 'Math.atan2(-Infinity, 5)#-1.5707963267948966', '#')]
    [TestCase('Atan2OfFiniteAndNegativeInfinity', 'Math.atan2(1, -Infinity) === Math.PI#true', '#')]
    [TestCase('Atan2OfNegativeAndInfinity', '1 / Math.atan2(-1, Infinity)#-Infinity', '#')]
    [TestCase('Atan2OfTinyQuotient', 'Math.atan2(1e-310, 1e10)#1e-320', '#')]
    [TestCase('Atan2OfVanishingQuotient', 'Math.atan2(5e-324, 1e308)#0', '#')]
    [TestCase('Atan2OfFarLargerFirstValue', 'Math.atan2(1e300, 1e-300)#1.5707963267948966', '#')]
    [TestCase('Atan2WithNaN', 'Math.atan2(NaN, 1)#NaN', '#')]
    [TestCase('PowSquareRoot', 'Math.pow(2, 0.5) === Math.SQRT2#true', '#')]
    [TestCase('PowCubeRoot', 'Math.pow(8, 1 / 3)#2', '#')]
    [TestCase('PowOfFraction', 'Math.pow(1.1, 10)#2.5937424601000023', '#')]
    [TestCase('PowOfTenth', 'Math.pow(0.1, 3)#0.0010000000000000002', '#')]
    [TestCase('PowNegativeExponent', 'Math.pow(10, -2)#0.01', '#')]
    [TestCase('PowReciprocal', 'Math.pow(7, -1)#0.14285714285714285', '#')]
    [TestCase('PowOfTenExact', 'Math.pow(10, 22)#1e+22', '#')]
    [TestCase('PowOfTenLarge', 'Math.pow(10, 308)#1e+308', '#')]
    [TestCase('PowOfTenSmall', 'Math.pow(10, -308)#1e-308', '#')]
    [TestCase('PowNegativeBaseOddExponent', 'Math.pow(-2, 3)#-8', '#')]
    [TestCase('PowNegativeBaseEvenExponent', 'Math.pow(-2, 4)#16', '#')]
    [TestCase('PowNegativeBaseNegativeExponent', 'Math.pow(-2, -3)#-0.125', '#')]
    [TestCase('PowNegativeBaseFraction', 'Math.pow(-8, 1 / 3)#NaN', '#')]
    [TestCase('PowNegativeBaseHugeEvenExponent', 'Math.pow(-1.5, 9007199254740992)#Infinity', '#')]
    [TestCase('PowNegativeBaseLargeOddExponent', 'Math.pow(-1.5, 4503599627370497)#-Infinity', '#')]
    [TestCase('PowSmallestValue', 'Math.pow(2, -1074)#5e-324', '#')]
    [TestCase('PowBelowSmallestValue', 'Math.pow(2, -1075)#0', '#')]
    [TestCase('PowSubnormalResult', 'Math.pow(2, -1050.5)#5.8612406e-317', '#')]
    [TestCase('PowLargestPowerOfTwo', 'Math.pow(2, 1023)#8.98846567431158e+307', '#')]
    [TestCase('PowOverflow', 'Math.pow(2, 1024)#Infinity', '#')]
    [TestCase('PowNegativeUnderflowKeepsSign', '1 / Math.pow(-0.5, 1075)#-Infinity', '#')]
    [TestCase('PowReciprocalOfSubnormal', 'Math.pow(5e-324, -1)#Infinity', '#')]
    [TestCase('PowReciprocalOfLargestValue', 'Math.pow(Number.MAX_VALUE, -1)#5.562684646268003e-309', '#')]
    [TestCase('PowSquareOfTinyValue', 'Math.pow(1.5e-160, 2)#2.25e-320', '#')]
    [TestCase('PowSquareUnderflow', 'Math.pow(1e-170, 2)#0', '#')]
    [TestCase('PowSquareOverflow', 'Math.pow(1e160, 2)#Infinity', '#')]
    [TestCase('PowBaseNextToOne', 'Math.pow(1.0000001, 1e9)#2.6881038582144647e+43', '#')]
    [TestCase('PowBaseJustBelowOneWithHugeExponent', 'Math.pow(0.9999999, 3000000000)#5.148123812906238e-131', '#')]
    [TestCase('PowOneToNaN', 'Math.pow(1, NaN)#NaN', '#')]
    [TestCase('PowOneToNegativeInfinity', 'Math.pow(1, -Infinity)#NaN', '#')]
    [TestCase('PowMinusOneToInfinity', 'Math.pow(-1, Infinity)#NaN', '#')]
    [TestCase('PowMinusOneToNegativeInfinity', 'Math.pow(-1, -Infinity)#NaN', '#')]
    [TestCase('PowNaNToNegativeZero', 'Math.pow(NaN, -0)#1', '#')]
    [TestCase('PowZeroToInfinity', 'Math.pow(0, Infinity)#0', '#')]
    [TestCase('PowInfinityToHalf', 'Math.pow(Infinity, 0.5)#Infinity', '#')]
    [TestCase('PowNegativeZeroToHalf', '1 / Math.pow(-0, 0.5)#Infinity', '#')]
    [TestCase('ExponentOperatorSquareRoot', '2 ** 0.5 === Math.SQRT2#true', '#')]
    [TestCase('ExponentOperatorFraction', '1.1 ** 10#2.5937424601000023', '#')]
    [TestCase('ExponentOperatorNegativeBase', '(-2) ** 3#-8', '#')]
    [TestCase('ExponentOperatorIsRightAssociative', '2 ** 3 ** 2#512', '#')]
    [TestCase('ExponentOperatorOneToInfinity', '1 ** Infinity#NaN', '#')]
    [TestCase('ExponentAssignment', '(function () { var x = 1.5; x **= 2.5; return x; })()#2.7556759606310752', '#')]
    [TestCase('SqrtOfNegativeSubnormal', 'Math.sqrt(-5e-324)#NaN', '#')]
    [TestCase('SqrtOfNegativeInfinity', 'Math.sqrt(-Infinity)#NaN', '#')]
    [TestCase('SqrtOfNaN', 'Math.sqrt(NaN)#NaN', '#')]
    [TestCase('SqrtOfInfinity', 'Math.sqrt(Infinity)#Infinity', '#')]
    [TestCase('SqrtOfSubnormal', 'Math.sqrt(5e-324)#2.2227587494850775e-162', '#')]
    procedure Function_Expression_ReturnsExpectedText(const Expression, Expected: string);
    {$IFDEF CPUX86}
    [Test]
    procedure Sinh_OnWin32_LeavesFloatingPointControlWordUnchanged;
    [Test]
    procedure Pow_OnWin32_LeavesFloatingPointControlWordUnchanged;
    {$ENDIF}
    [Test]
    [TestCase('Sqrt', 'sqrt', '#')]
    [TestCase('Exp', 'exp', '#')]
    [TestCase('Expm1', 'expm1', '#')]
    [TestCase('Log', 'log', '#')]
    [TestCase('Log1p', 'log1p', '#')]
    [TestCase('Log2', 'log2', '#')]
    [TestCase('Log10', 'log10', '#')]
    [TestCase('Sinh', 'sinh', '#')]
    [TestCase('Cosh', 'cosh', '#')]
    [TestCase('Tanh', 'tanh', '#')]
    [TestCase('Asinh', 'asinh', '#')]
    [TestCase('Acosh', 'acosh', '#')]
    [TestCase('Atanh', 'atanh', '#')]
    [TestCase('Cbrt', 'cbrt', '#')]
    [TestCase('Sin', 'sin', '#')]
    [TestCase('Cos', 'cos', '#')]
    [TestCase('Tan', 'tan', '#')]
    [TestCase('Asin', 'asin', '#')]
    [TestCase('Acos', 'acos', '#')]
    [TestCase('Atan', 'atan', '#')]
    procedure Function_OfNaNOfEitherSignWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string);
    [Test]
    [TestCase('SqrtOfMinusFour', 'sqrt#-4', '#')]
    [TestCase('LogOfMinusOne', 'log#-1', '#')]
    [TestCase('Log2OfMinusOne', 'log2#-1', '#')]
    [TestCase('Log10OfMinusOne', 'log10#-1', '#')]
    [TestCase('Log1pOfMinusTwo', 'log1p#-2', '#')]
    [TestCase('AcoshOfZero', 'acosh#0', '#')]
    [TestCase('AtanhOfTwo', 'atanh#2', '#')]
    [TestCase('AtanhOfMinusTwo', 'atanh#-2', '#')]
    [TestCase('AsinOfTwo', 'asin#2', '#')]
    [TestCase('AcosOfTwo', 'acos#2', '#')]
    procedure Function_OutsideDomainWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string; const Argument: Integer);
    [Test]
    [TestCase('Sin', 'sin', '#')]
    [TestCase('Cos', 'cos', '#')]
    [TestCase('Tan', 'tan', '#')]
    procedure Function_OfInfinityWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string);
    [Test]
    [TestCase('Exp', 'exp#1000', '#')]
    [TestCase('Expm1', 'expm1#1000', '#')]
    [TestCase('Sinh', 'sinh#1000', '#')]
    [TestCase('Cosh', 'cosh#1000', '#')]
    [TestCase('Log1pOfMinusOne', 'log1p#-1', '#')]
    [TestCase('AtanhOfOne', 'atanh#1', '#')]
    [TestCase('LogOfZero', 'log#0', '#')]
    procedure Function_BeyondFiniteRangeWithFloatingPointExceptionsEnabled_ReturnsInfinity(const Name: string; const Argument: Integer);
    [Test]
    procedure Pow_OverflowWithFloatingPointExceptionsEnabled_ReturnsInfinity;
    [Test]
    procedure Pow_ZeroToNegativeWithFloatingPointExceptionsEnabled_ReturnsInfinity;
    [Test]
    procedure Pow_NegativeBaseToFractionWithFloatingPointExceptionsEnabled_ReturnsNaN;
    [Test]
    procedure Atan2_OfNaNWithFloatingPointExceptionsEnabled_ReturnsNaN;
    [Test]
    procedure Hypot_BeyondFiniteRangeWithFloatingPointExceptionsEnabled_ReturnsInfinity;
    [Test]
    procedure Hypot_LargestFiniteResultWithFloatingPointExceptionsEnabled_StaysFinite;
  end;

implementation

uses
  System.SysUtils,
  JS4D.Binary64,
  JS4D.StrictMath,
  JS4D.StrictPower,
  JS4D.StrictTrigonometry;

const
  UNKNOWN_FUNCTION = 'Unknown strict function: %s';
  HALF = 0.5;
  LARGE_LEG = 1.5e308;
  POSITIVE_NAN: TJSDoubleBits = (Bits: $7FF8000000000000);
  NEGATIVE_NAN: TJSDoubleBits = (Bits: $FFF8000000000000);
  LARGEST_FINITE: TJSDoubleBits = (Bits: $7FEFFFFFFFFFFFFF);
  STRICT_FUNCTIONS: array[0..19] of TMathFunctionsTests.TNamedFunction = (
    (Name: 'sqrt'; Compute: TJSStrictMath.Sqrt),
    (Name: 'exp'; Compute: TJSStrictMath.Exp),
    (Name: 'expm1'; Compute: TJSStrictMath.Expm1),
    (Name: 'log'; Compute: TJSStrictMath.Log),
    (Name: 'log1p'; Compute: TJSStrictMath.Log1p),
    (Name: 'log2'; Compute: TJSStrictMath.Log2),
    (Name: 'log10'; Compute: TJSStrictMath.Log10),
    (Name: 'sinh'; Compute: TJSStrictMath.Sinh),
    (Name: 'cosh'; Compute: TJSStrictMath.Cosh),
    (Name: 'tanh'; Compute: TJSStrictMath.Tanh),
    (Name: 'asinh'; Compute: TJSStrictMath.Asinh),
    (Name: 'acosh'; Compute: TJSStrictMath.Acosh),
    (Name: 'atanh'; Compute: TJSStrictMath.Atanh),
    (Name: 'cbrt'; Compute: TJSStrictMath.Cbrt),
    (Name: 'sin'; Compute: TJSStrictTrigonometry.Sin),
    (Name: 'cos'; Compute: TJSStrictTrigonometry.Cos),
    (Name: 'tan'; Compute: TJSStrictTrigonometry.Tan),
    (Name: 'asin'; Compute: TJSStrictTrigonometry.Asin),
    (Name: 'acos'; Compute: TJSStrictTrigonometry.Acos),
    (Name: 'atan'; Compute: TJSStrictTrigonometry.Atan));

procedure TMathFunctionsTests.Function_Expression_ReturnsExpectedText(const Expression, Expected: string);
begin
  const Actual = TextOf(Expression);

  Assert.AreEqual(Expected, Actual);
end;

{$IFDEF CPUX86}
procedure TMathFunctionsTests.Sinh_OnWin32_LeavesFloatingPointControlWordUnchanged;
begin
  const ControlWordBefore = Get8087CW;

  const Actual = TextOf('Math.sinh(1)');

  const ControlWordAfter = Get8087CW;
  Assert.AreEqual('1.1752011936438014', Actual);
  Assert.AreEqual(ControlWordBefore, ControlWordAfter);
end;
procedure TMathFunctionsTests.Pow_OnWin32_LeavesFloatingPointControlWordUnchanged;
begin
  const ControlWordBefore = Get8087CW;

  const Actual = TextOf('Math.pow(1.1, 10)');

  const ControlWordAfter = Get8087CW;
  Assert.AreEqual('2.5937424601000023', Actual);
  Assert.AreEqual(ControlWordBefore, ControlWordAfter);
end;
{$ENDIF}

class function TMathFunctionsTests.GetStrictFunction(const Name: string): TStrictFunction;
begin
  for var Candidate in STRICT_FUNCTIONS do
  begin
    const IsRequested = (Candidate.Name = Name);
    if IsRequested then
    begin
      Result := Candidate.Compute;
      Exit;
    end;
  end;

  raise ENotSupportedException.CreateFmt(UNKNOWN_FUNCTION, [Name]);
end;

class function TMathFunctionsTests.ComputeWithExceptionsEnabled(const Compute: TStrictComputation): Double;
begin
  const SavedMask = SetExceptionMask(QUIET_EXCEPTIONS);
  try
    Result := Compute();
  finally
    SetExceptionMask(SavedMask);
  end;
end;

class function TMathFunctionsTests.ApplyWithExceptionsEnabled(const Name: string; const Argument: Double): Double;
begin
  const StrictFunction = GetStrictFunction(Name);

  Result := ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := StrictFunction(Argument);
    end);
end;

procedure TMathFunctionsTests.Function_OfNaNOfEitherSignWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string);
begin
  const OfPositive = ApplyWithExceptionsEnabled(Name, POSITIVE_NAN.Value);
  const OfNegative = ApplyWithExceptionsEnabled(Name, NEGATIVE_NAN.Value);

  const IsNotANumberForPositive = IsNan(OfPositive);
  const IsNotANumberForNegative = IsNan(OfNegative);
  Assert.IsTrue(IsNotANumberForPositive, Name);
  Assert.IsTrue(IsNotANumberForNegative, Name);
end;

procedure TMathFunctionsTests.Function_OutsideDomainWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string; const Argument: Integer);
begin
  const Actual = ApplyWithExceptionsEnabled(Name, Argument);

  const IsNotANumber = IsNan(Actual);
  Assert.IsTrue(IsNotANumber, Name);
end;

procedure TMathFunctionsTests.Function_OfInfinityWithFloatingPointExceptionsEnabled_ReturnsNaN(const Name: string);
begin
  const Actual = ApplyWithExceptionsEnabled(Name, Infinity);

  const IsNotANumber = IsNan(Actual);
  Assert.IsTrue(IsNotANumber, Name);
end;

procedure TMathFunctionsTests.Function_BeyondFiniteRangeWithFloatingPointExceptionsEnabled_ReturnsInfinity(const Name: string; const Argument: Integer);
begin
  const Actual = ApplyWithExceptionsEnabled(Name, Argument);

  const IsBeyondFiniteRange = IsInfinite(Actual);
  Assert.IsTrue(IsBeyondFiniteRange, Name);
end;

procedure TMathFunctionsTests.Pow_OverflowWithFloatingPointExceptionsEnabled_ReturnsInfinity;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictPower.Power(10, 400);
    end);

  const IsBeyondFiniteRange = IsInfinite(Actual);
  Assert.IsTrue(IsBeyondFiniteRange);
end;

procedure TMathFunctionsTests.Pow_ZeroToNegativeWithFloatingPointExceptionsEnabled_ReturnsInfinity;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictPower.Power(0, -1);
    end);

  const IsBeyondFiniteRange = IsInfinite(Actual);
  Assert.IsTrue(IsBeyondFiniteRange);
end;

procedure TMathFunctionsTests.Pow_NegativeBaseToFractionWithFloatingPointExceptionsEnabled_ReturnsNaN;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictPower.Power(-8, HALF);
    end);

  const IsNotANumber = IsNan(Actual);
  Assert.IsTrue(IsNotANumber);
end;

procedure TMathFunctionsTests.Atan2_OfNaNWithFloatingPointExceptionsEnabled_ReturnsNaN;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictTrigonometry.Atan2(POSITIVE_NAN.Value, 1);
    end);

  const IsNotANumber = IsNan(Actual);
  Assert.IsTrue(IsNotANumber);
end;

procedure TMathFunctionsTests.Hypot_BeyondFiniteRangeWithFloatingPointExceptionsEnabled_ReturnsInfinity;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictMath.Hypot([LARGE_LEG, LARGE_LEG], LARGE_LEG);
    end);

  const IsBeyondFiniteRange = IsInfinite(Actual);
  Assert.IsTrue(IsBeyondFiniteRange);
end;

procedure TMathFunctionsTests.Hypot_LargestFiniteResultWithFloatingPointExceptionsEnabled_StaysFinite;
begin
  const Actual = ComputeWithExceptionsEnabled(
    function: Double
    begin
      Result := TJSStrictMath.Hypot([LARGEST_FINITE.Value, 0], LARGEST_FINITE.Value);
    end);

  Assert.AreEqual<Double>(LARGEST_FINITE.Value, Actual);
end;

end.
