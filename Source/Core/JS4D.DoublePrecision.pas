unit JS4D.DoublePrecision;

// Runs a calculation with the floating-point registers at the precision of a Double.
//
// Win32 computes in the 80-bit registers of the x87, which rounds a Double result twice and so gives other
// bits than Win64 and Linux64. For the duration of a call the registers are narrowed to 53 bits and put back
// afterwards. The other platforms compute in SSE registers and need no change.
//
// Most floating-point routines of the RTL lose accuracy while the registers are narrowed; a kernel calls none
// of them but Sqrt and Abs.

{$SCOPEDENUMS ON}

interface

type
  TJSDoubleKernel = function(const Value: Double): Double;
  TJSDoublePairKernel = function(const Left, Right: Double): Double;
  TJSDoubleSeriesKernel = function(const Values: TArray<Double>; const Largest: Double): Double;

  TJSDoublePrecision = class
  private
    {$IFDEF CPUX86}
    class function Narrow: Word; static;
    class procedure Restore(const Saved: Word); static;
    {$ENDIF}

  public
    class function Evaluate(const Kernel: TJSDoubleKernel; const Value: Double): Double; overload; static;
    class function Evaluate(const Kernel: TJSDoublePairKernel; const Left, Right: Double): Double; overload; static;
    class function Evaluate(const Kernel: TJSDoubleSeriesKernel; const Values: TArray<Double>;
                            const Largest: Double): Double; overload; static;
  end;

implementation

{ TJSDoublePrecision }

{$IFDEF CPUX86}
class function TJSDoublePrecision.Narrow: Word;
asm
  PUSH  EAX
  FNSTCW WORD PTR [ESP]
  MOV   AX, [ESP]
  MOV   DX, AX
  AND   DX, $FCFF
  OR    DX, $0200
  MOV   [ESP], DX
  FLDCW WORD PTR [ESP]
  POP   EDX
end;

class procedure TJSDoublePrecision.Restore(const Saved: Word);
asm
  PUSH  EAX
  FLDCW WORD PTR [ESP]
  POP   EAX
end;
{$ENDIF}

class function TJSDoublePrecision.Evaluate(const Kernel: TJSDoubleKernel; const Value: Double): Double;
begin
  {$IFDEF CPUX86}
  const Saved = Narrow;
  try
    Result := Kernel(Value);
  finally
    Restore(Saved);
  end;
  {$ELSE}
  Result := Kernel(Value);
  {$ENDIF}
end;

class function TJSDoublePrecision.Evaluate(const Kernel: TJSDoublePairKernel; const Left, Right: Double): Double;
begin
  {$IFDEF CPUX86}
  const Saved = Narrow;
  try
    Result := Kernel(Left, Right);
  finally
    Restore(Saved);
  end;
  {$ELSE}
  Result := Kernel(Left, Right);
  {$ENDIF}
end;

class function TJSDoublePrecision.Evaluate(const Kernel: TJSDoubleSeriesKernel; const Values: TArray<Double>;
                                           const Largest: Double): Double;
begin
  {$IFDEF CPUX86}
  const Saved = Narrow;
  try
    Result := Kernel(Values, Largest);
  finally
    Restore(Saved);
  end;
  {$ELSE}
  Result := Kernel(Values, Largest);
  {$ENDIF}
end;

end.
