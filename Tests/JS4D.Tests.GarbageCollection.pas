unit JS4D.Tests.GarbageCollection;

{$SCOPEDENUMS ON}

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  JS4D.Types,
  JS4D.Errors,
  JS4D.Engine,
  JS4D.Tests.Support;

type
  [TestFixture]
  TGarbageCollectionTests = class
  private
    const
      EXECUTIONS_TO_WARM_UP = 200;
      EXECUTIONS_TO_MEASURE = 4000;
      MAX_HEAP_GROWTH_BYTES = 512 * 1024;
      COLLECT_FUNCTION = 'collect';

    var
      FEngine: TJSEngine;

    procedure AssertReturnsOneAfterCollection(const Steps: TArray<string>; const Expression: string);
    procedure RegisterCollectFunction;
    function HeapGrowthOver(const Script: string; const CollectsAfterEachRun: Boolean): Int64;

  public
    [Setup]
    procedure Setup;

    [TearDown]
    procedure TearDown;

    [Test]
    procedure CollectGarbage_FunctionReturnedByFunctionOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_ArrowReturnedByArrowOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionReturnedByMethodOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionYieldedByGeneratorOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionReturnedByAsyncFunctionOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionReturnedByDynamicFunctionOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionCreatedByHostCallOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInMapValue_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInMapKey_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInSet_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInWeakMapValue_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInArrayIterator_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnlyInMapIterator_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnBufferOfTypedArray_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionOnBufferOfDataView_StaysCallable;

    [Test]
    procedure CollectGarbage_GetterOnTypedArray_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionPropertyOfTypedArray_StaysCallable;

    [Test]
    procedure CollectGarbage_TargetOfBoundFunction_StaysCallable;

    [Test]
    procedure CollectGarbage_ThisOfBoundFunction_KeepsItsMethods;

    [Test]
    procedure CollectGarbage_ArgumentOfBoundFunction_StaysCallable;

    [Test]
    procedure CollectGarbage_GetterOnly_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionUnderSymbolKey_StaysCallable;

    [Test]
    procedure CollectGarbage_ProxyHandlerTrap_StaysCallable;

    [Test]
    procedure CollectGarbage_FunctionInLocalOfSuspendedGenerator_StaysCallable;

    [Test]
    procedure CollectGarbage_FinallyCallbackOfPendingPromise_StillRuns;

    [Test]
    procedure CollectGarbage_ValueCollectedByPendingPromiseAll_StaysCallable;

    [Test]
    procedure CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalled;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_KeepsLocalsOfCallers;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_KeepsTheRunningScript;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_CollectsBeforeTheNextRun;

    [Test]
    procedure CollectGarbage_UnreachableBoundFunctions_AreReclaimed;
  end;

implementation

procedure TGarbageCollectionTests.Setup;
begin
  FEngine := TJSEngine.Create;
end;

procedure TGarbageCollectionTests.TearDown;
begin
  FEngine.Free;
end;

procedure TGarbageCollectionTests.AssertReturnsOneAfterCollection(const Steps: TArray<string>; const Expression: string);
begin
  for var Step in Steps do
  begin
    FEngine.Execute(Step);
  end;

  FEngine.CollectGarbage;
  const Actual = FEngine.Evaluate(Expression);

  Assert.AreEqual(Double(1), Actual.ToNumber, Expression);
end;

procedure TGarbageCollectionTests.RegisterCollectFunction;
begin
  FEngine.RegisterFunction(COLLECT_FUNCTION,
    function(const This: IJSObject; const Args: TArray<TJSValue>): TJSValue
    begin
      FEngine.CollectGarbage;
      Result := TJSValue.CreateUndefined;
    end);
end;

function TGarbageCollectionTests.HeapGrowthOver(const Script: string; const CollectsAfterEachRun: Boolean): Int64;
begin
  for var Run := 1 to EXECUTIONS_TO_WARM_UP do
  begin
    FEngine.Execute(Script);
  end;
  FEngine.CollectGarbage;

  const Before = TJSTestSupport.AllocatedBytes;
  for var Run := 1 to EXECUTIONS_TO_MEASURE do
  begin
    FEngine.Execute(Script);
    if CollectsAfterEachRun then
      FEngine.CollectGarbage;
  end;

  Result := TJSTestSupport.AllocatedBytes - Before;
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionReturnedByFunctionOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['function make() { return function() { return 1; }; }',
                                   'var made = make(); make = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_ArrowReturnedByArrowOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var make = () => () => 1;',
                                   'var made = make(); make = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionReturnedByMethodOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['class Maker { make() { return function() { return 1; }; } }',
                                   'var made = new Maker().make(); Maker = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionYieldedByGeneratorOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['function* make() { yield function() { return 1; }; } var pending = make(); make = null;',
                                   'var made = pending.next().value; pending = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionReturnedByAsyncFunctionOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var made; async function make() { await null; return function() { return 1; }; }',
                                   'make().then(function(result) { made = result; }); make = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionReturnedByDynamicFunctionOfEarlierScript_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var make = new Function("return function() { return 1; };");',
                                   'var made = make(); make = null;'],
                                  'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionCreatedByHostCallOfEarlierScript_StaysCallable;
begin
  const Make = FEngine.Execute('var made; (function() { made = function() { return 1; }; })');

  var MakeFunction: IJSFunction;
  Assert.IsTrue(Make.TryGetFunction(MakeFunction));
  MakeFunction.Call(nil, []);
  MakeFunction := nil;

  AssertReturnsOneAfterCollection([], 'made()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInMapValue_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var map = new Map(); map.set(1, function() { return 1; });'], 'map.get(1)()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInMapKey_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var map = new Map(); map.set(function() { return 1; }, 0);'],
                                  'map.keys().next().value()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInSet_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var set = new Set(); set.add(function() { return 1; });'],
                                  'set.values().next().value()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInWeakMapValue_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var key = {}; var weak = new WeakMap(); weak.set(key, function() { return 1; });'],
                                  'weak.get(key)()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInArrayIterator_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var iterator = [function() { return 1; }][Symbol.iterator]();'],
                                  'iterator.next().value()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnlyInMapIterator_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var iterator = new Map([[1, function() { return 1; }]]).values();'],
                                  'iterator.next().value()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnBufferOfTypedArray_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var bytes = new Uint8Array(4); bytes.buffer.read = function() { return 1; };'],
                                  'bytes.buffer.read()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionOnBufferOfDataView_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var view = new DataView(new ArrayBuffer(4)); view.buffer.read = function() { return 1; };'],
                                  'view.buffer.read()');
end;

procedure TGarbageCollectionTests.CollectGarbage_GetterOnTypedArray_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var bytes = new Uint8Array(4); Object.defineProperty(bytes, "one", { get: function() { return 1; } });'],
                                  'bytes.one');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionPropertyOfTypedArray_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var bytes = new Uint8Array(4); bytes.read = function() { return 1; };'], 'bytes.read()');
end;

procedure TGarbageCollectionTests.CollectGarbage_TargetOfBoundFunction_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['function target() { return 1; }',
                                   'var bound = target.bind(null); target = null;'],
                                  'bound()');
end;

procedure TGarbageCollectionTests.CollectGarbage_ThisOfBoundFunction_KeepsItsMethods;
begin
  AssertReturnsOneAfterCollection(['var owner = { read: function() { return 1; } };',
                                   'var bound = function() { return this.read(); }.bind(owner); owner = null;'],
                                  'bound()');
end;

procedure TGarbageCollectionTests.CollectGarbage_ArgumentOfBoundFunction_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var bound = function(callback) { return callback(); }.bind(null, function() { return 1; });'],
                                  'bound()');
end;

procedure TGarbageCollectionTests.CollectGarbage_GetterOnly_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var holder = {}; Object.defineProperty(holder, "one", { get: function() { return 1; } });'],
                                  'holder.one');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionUnderSymbolKey_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var key = Symbol(); var holder = {}; holder[key] = function() { return 1; };'],
                                  'holder[key]()');
end;

procedure TGarbageCollectionTests.CollectGarbage_ProxyHandlerTrap_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['var proxy = new Proxy({}, { get: function() { return 1; } });'], 'proxy.anything');
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionInLocalOfSuspendedGenerator_StaysCallable;
begin
  AssertReturnsOneAfterCollection(['function* make() { var local = function() { return 1; }; yield 0; yield local; }',
                                   'var pending = make(); pending.next(); make = null;'],
                                  'pending.next().value()');
end;

procedure TGarbageCollectionTests.CollectGarbage_FinallyCallbackOfPendingPromise_StillRuns;
begin
  FEngine.Execute('var ran = 0; var settle; var pending = new Promise(function(resolve) { settle = resolve; });');
  FEngine.Execute('pending.finally(function() { ran = 1; });');
  FEngine.CollectGarbage;

  FEngine.Execute('settle(5);');

  Assert.AreEqual(Double(1), FEngine.Evaluate('ran').ToNumber);
end;

procedure TGarbageCollectionTests.CollectGarbage_ValueCollectedByPendingPromiseAll_StaysCallable;
begin
  FEngine.Execute('var first; var settle; var pending = new Promise(function(resolve) { settle = resolve; });');
  FEngine.Execute('Promise.all([Promise.resolve(function() { return 1; }), pending])' +
                  '.then(function(values) { first = values[0]; });');
  FEngine.CollectGarbage;

  FEngine.Execute('settle(0);');

  Assert.AreEqual(Double(1), FEngine.Evaluate('first()').ToNumber);
end;

procedure TGarbageCollectionTests.CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalled;
begin
  const Held = FEngine.Execute('(function() { return 1; })');
  var HeldFunction: IJSFunction;
  Assert.IsTrue(Held.TryGetFunction(HeldFunction));

  FEngine.CollectGarbage;

  Assert.WillRaise(
    procedure
    begin
      HeldFunction.Call(nil, []);
    end,
    EJSTypeError);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_KeepsLocalsOfCallers;
begin
  RegisterCollectFunction;

  const Actual = FEngine.Execute('function inner() { collect(); }' +
                                 'function outer() { var local = function() { return 1; }; inner(); return local(); }' +
                                 'outer()');

  Assert.AreEqual(Double(1), Actual.ToNumber);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_KeepsTheRunningScript;
begin
  RegisterCollectFunction;

  const Actual = FEngine.Execute('collect(); (function() { return 1; })()');

  Assert.AreEqual(Double(1), Actual.ToNumber);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_CollectsBeforeTheNextRun;
begin
  RegisterCollectFunction;
  const Script = 'function make(n) { var f = function() { return n * 2; }; return f(); } make(21); collect();';

  const Growth = HeapGrowthOver(Script, False);

  Assert.IsTrue(Growth < MAX_HEAP_GROWTH_BYTES, Format('Heap grew by %d bytes', [Growth]));
end;

procedure TGarbageCollectionTests.CollectGarbage_UnreachableBoundFunctions_AreReclaimed;
begin
  const Script = 'var bound = function() { return 1; }.bind({ payload: [1, 2, 3] }); bound = null;';

  const Growth = HeapGrowthOver(Script, True);

  Assert.IsTrue(Growth < MAX_HEAP_GROWTH_BYTES, Format('Heap grew by %d bytes', [Growth]));
end;

end.
