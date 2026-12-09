unit JS4D.Tests.TryStatement;

{$SCOPEDENUMS ON}

interface

uses
  DUnitX.TestFramework,
  JS4D.Tests.Support;

type
  [TestFixture]
  TTryStatementTests = class(TJSEngineTestCase)
  public
    [Test]
    procedure Return_InsideTryBlock_ReturnsValueWithoutRunningCatch;

    [Test]
    procedure Return_InsideTryBlock_RunsFinalizer;

    [Test]
    procedure Return_InsideCatchBlock_RunsFinalizer;

    [Test]
    procedure Break_InsideTryBlock_LeavesLoopWithoutRunningCatch;

    [Test]
    procedure Continue_InsideTryBlock_SkipsToNextIterationWithoutRunningCatch;

    [Test]
    procedure Throw_InsideTryWithoutCatch_RunsFinalizerBeforePropagating;

    [Test]
    procedure Return_InsideFinalizer_OverridesTryResult;

    [Test]
    procedure Throw_InsideTryWithCatch_RunsCatchThenFinalizer;

    [Test]
    [TestCase('Return', 'function leave() { try { throw 1; } catch (e) { return 1; } }#return', '#')]
    [TestCase('Throw', 'function leave() { try { throw 1; } catch (e) { throw 1; } }#throw', '#')]
    [TestCase('Break', 'function leave() { for (;;) { try { throw 1; } catch (e) { break; } } return 1; }#break', '#')]
    procedure LeaveCatchBlock_ManyTimesInOneThread_KeepsRunning(const Declaration: string; const Kind: string);
  end;

implementation

uses
  System.SysUtils;

const
  LOG_DECLARATION = 'var log = 0;';
  CATCH_BLOCK_EXITS = 100;

procedure TTryStatementTests.Return_InsideTryBlock_ReturnsValueWithoutRunningCatch;
begin
  const Script =
    'function f() { try { return 1; } catch (e) { return 2; } }' + sLineBreak +
    'f()';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(1.0, Actual);
end;

procedure TTryStatementTests.Return_InsideTryBlock_RunsFinalizer;
begin
  const Script =
    LOG_DECLARATION + sLineBreak +
    'function f() { try { return 1; } finally { log = 5; } }' + sLineBreak +
    'f() + log';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(6.0, Actual);
end;

procedure TTryStatementTests.Return_InsideCatchBlock_RunsFinalizer;
begin
  const Script =
    LOG_DECLARATION + sLineBreak +
    'function f() { try { throw 1; } catch (e) { return 2; } finally { log = 5; } }' + sLineBreak +
    'f() + log';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(7.0, Actual);
end;

procedure TTryStatementTests.Break_InsideTryBlock_LeavesLoopWithoutRunningCatch;
begin
  const Script =
    'var count = 0;' + sLineBreak +
    'for (var i = 0; i < 5; i++) {' + sLineBreak +
    '  try { if (i === 2) { break; } count++; } catch (e) { count = 100; }' + sLineBreak +
    '}' + sLineBreak +
    'count';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(2.0, Actual);
end;

procedure TTryStatementTests.Continue_InsideTryBlock_SkipsToNextIterationWithoutRunningCatch;
begin
  const Script =
    'var count = 0;' + sLineBreak +
    'for (var i = 0; i < 5; i++) {' + sLineBreak +
    '  try { if (i === 2) { continue; } count++; } catch (e) { count = 100; }' + sLineBreak +
    '}' + sLineBreak +
    'count';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(4.0, Actual);
end;

procedure TTryStatementTests.Throw_InsideTryWithoutCatch_RunsFinalizerBeforePropagating;
begin
  const Script =
    LOG_DECLARATION + sLineBreak +
    'try { try { throw 1; } finally { log = 7; } } catch (e) { }' + sLineBreak +
    'log';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(7.0, Actual);
end;

procedure TTryStatementTests.Return_InsideFinalizer_OverridesTryResult;
begin
  const Script =
    'function f() { try { return 1; } finally { return 3; } }' + sLineBreak +
    'f()';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(3.0, Actual);
end;

procedure TTryStatementTests.Throw_InsideTryWithCatch_RunsCatchThenFinalizer;
begin
  const Script =
    LOG_DECLARATION + sLineBreak +
    'try { throw 4; } catch (e) { log = e; } finally { log = log * 2; }' + sLineBreak +
    'log';

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(8.0, Actual);
end;

procedure TTryStatementTests.LeaveCatchBlock_ManyTimesInOneThread_KeepsRunning(const Declaration: string;
                                                                              const Kind: string);
begin
  const Script = Format('%s var left = 0; for (var i = 0; i < %d; i++) { try { leave(); } catch (e) { } left++; } left',
                        [Declaration, CATCH_BLOCK_EXITS]);

  const Actual: Double = EvaluateNumber(Script);

  Assert.AreEqual<Double>(CATCH_BLOCK_EXITS, Actual, Kind);
end;

end.
