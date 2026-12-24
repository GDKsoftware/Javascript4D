unit JS4D.Tests.GarbageCollection;

{$SCOPEDENUMS ON}

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  JS4D.PropertyKey,
  JS4D.Types,
  JS4D.Errors,
  JS4D.Engine,
  JS4D.Tests.Support;

const
  VALUE_SEPARATOR = '#';

type
  [TestFixture]
  TGarbageCollectionTests = class(TJSEngineTestCase)
  private
    procedure RegisterCollectFunction;
    function HoldUnreachableFunction: IJSFunction;
    procedure AssertRaisesTypeErrorWhenCalled(const Held: IJSFunction);
    procedure WarmUp(const Script: string);
    function MeasureHeapGrowth(const Script: string): Int64;
    function MeasureHeapGrowthWithCollections(const Script: string): Int64;
    procedure AssertHeapStaysBounded(const Growth: Int64);

  public
    [Test]
    [TestCase('FunctionReturnedByFunctionOfEarlierScript', 'function make() { return function() { return 1; }; }|var made = make(); make = null;#made()', VALUE_SEPARATOR)]
    [TestCase('ArrowReturnedByArrowOfEarlierScript', 'var make = () => () => 1;|var made = make(); make = null;#made()', VALUE_SEPARATOR)]
    [TestCase('FunctionReturnedByMethodOfEarlierScript', 'class Maker { make() { return function() { return 1; }; } }|var made = new Maker().make(); Maker = null;#made()', VALUE_SEPARATOR)]
    [TestCase('FunctionYieldedByGeneratorOfEarlierScript', 'function* make() { yield function() { return 1; }; } var pending = make(); make = null;|var made = pending.next().value; pending = null;#made()', VALUE_SEPARATOR)]
    [TestCase('FunctionReturnedByAsyncFunctionOfEarlierScript', 'var made; async function make() { await null; return function() { return 1; }; }|make().then(function(result) { made = result; }); make = null;#made()', VALUE_SEPARATOR)]
    [TestCase('FunctionReturnedByDynamicFunctionOfEarlierScript', 'var make = new Function("return function() { return 1; };");|var made = make(); make = null;#made()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInMapValue', 'var map = new Map(); map.set(1, function() { return 1; });#map.get(1)()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInMapKey', 'var map = new Map(); map.set(function() { return 1; }, 0);#map.keys().next().value()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInSet', 'var set = new Set(); set.add(function() { return 1; });#set.values().next().value()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInWeakMapValue', 'var key = {}; var weak = new WeakMap(); weak.set(key, function() { return 1; });#weak.get(key)()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInArrayIterator', 'var iterator = [function() { return 1; }][Symbol.iterator]();#iterator.next().value()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInMapIterator', 'var iterator = new Map([[1, function() { return 1; }]]).values();#iterator.next().value()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnlyInSetIterator', 'var iterator = new Set([function() { return 1; }]).values();#iterator.next().value()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnBufferOfTypedArray', 'var bytes = new Uint8Array(4); bytes.buffer.read = function() { return 1; };#bytes.buffer.read()', VALUE_SEPARATOR)]
    [TestCase('FunctionOnBufferOfDataView', 'var view = new DataView(new ArrayBuffer(4)); view.buffer.read = function() { return 1; };#view.buffer.read()', VALUE_SEPARATOR)]
    [TestCase('GetterOnTypedArray', 'var bytes = new Uint8Array(4); Object.defineProperty(bytes, "one", { get: function() { return 1; } });#bytes.one', VALUE_SEPARATOR)]
    [TestCase('FunctionPropertyOfTypedArray', 'var bytes = new Uint8Array(4); bytes.read = function() { return 1; };#bytes.read()', VALUE_SEPARATOR)]
    [TestCase('TargetOfBoundFunction', 'function target() { return 1; }|var bound = target.bind(null); target = null;#bound()', VALUE_SEPARATOR)]
    [TestCase('ThisOfBoundFunction', 'var owner = { read: function() { return 1; } };|var bound = function() { return this.read(); }.bind(owner); owner = null;#bound()', VALUE_SEPARATOR)]
    [TestCase('ArgumentOfBoundFunction', 'var bound = function(callback) { return callback(); }.bind(null, function() { return 1; });#bound()', VALUE_SEPARATOR)]
    [TestCase('GetterOnly', 'var holder = {}; Object.defineProperty(holder, "one", { get: function() { return 1; } });#holder.one', VALUE_SEPARATOR)]
    [TestCase('SetterOnly', 'var stored = 0; var holder = {}; Object.defineProperty(holder, "one", { set: function(value) { stored = value; } });#(holder.one = 1, stored)', VALUE_SEPARATOR)]
    [TestCase('FunctionUnderSymbolKey', 'var key = Symbol(); var holder = {}; holder[key] = function() { return 1; };#holder[key]()', VALUE_SEPARATOR)]
    [TestCase('ProxyHandlerTrap', 'var proxy = new Proxy({}, { get: function() { return 1; } });#proxy.anything', VALUE_SEPARATOR)]
    [TestCase('MethodOfProxyTarget', 'var proxy = new Proxy({ read: function() { return 1; } }, {});#proxy.read()', VALUE_SEPARATOR)]
    [TestCase('MethodOfRevocableProxyTarget', 'var revocable = Proxy.revocable({ read: function() { return 1; } }, {});#revocable.proxy.read()', VALUE_SEPARATOR)]
    [TestCase('FunctionInArgumentsObject', 'var kept = (function() { return arguments; })(function() { return 1; });#kept[0]()', VALUE_SEPARATOR)]
    [TestCase('FunctionInLocalOfSuspendedGenerator', 'function* make() { var local = function() { return 1; }; yield 0; yield local; }|var pending = make(); pending.next(); make = null;#pending.next().value()', VALUE_SEPARATOR)]
    procedure CollectGarbage_FunctionReachableFromGlobal_StaysCallable(const Steps: string; const Expression: string);

    [Test]
    [TestCase('WeakSetEntry', 'var weak = new WeakSet(); (function() { var made = function() { return 1; }; weak.add(made); return made; })()', VALUE_SEPARATOR)]
    [TestCase('WeakMapKey', 'var weak = new WeakMap(); (function() { var made = function() { return 1; }; weak.set(made, 0); return made; })()', VALUE_SEPARATOR)]
    [TestCase('PropertyOfTypedArrayInIterator', 'var iterator; (function() { var bytes = new Uint8Array(1); var made = function() { return 1; }; bytes.read = made; iterator = bytes.values(); return made; })()', VALUE_SEPARATOR)]
    procedure CollectGarbage_FunctionHeldByHostAndReachableThrough_StaysCallable(const Script: string);

    [Test]
    [TestCase('FinallyCallback', 'var ran = 0; pending.finally(function() { ran = 1; });#settle(5);#ran', VALUE_SEPARATOR)]
    [TestCase('ThenCallback', 'var ran = 0; pending.then(function() { ran = 1; });#settle(5);#ran', VALUE_SEPARATOR)]
    [TestCase('CatchCallback', 'var ran = 0; pending.catch(function() { ran = 1; });#fail(5);#ran', VALUE_SEPARATOR)]
    [TestCase('ValueCollectedByAll', 'var first; Promise.all([Promise.resolve(function() { return 1; }), pending]).then(function(values) { first = values[0]; });#settle(0);#first()', VALUE_SEPARATOR)]
    [TestCase('ValueCollectedByAllSettled', 'var first; Promise.allSettled([Promise.resolve(function() { return 1; }), pending]).then(function(results) { first = results[0].value; });#settle(0);#first()', VALUE_SEPARATOR)]
    [TestCase('ReactionOfAny', 'var first; Promise.any([Promise.reject(0), pending]).then(function(value) { first = value; });#settle(function() { return 1; });#first()', VALUE_SEPARATOR)]
    [TestCase('ReactionOfRace', 'var first; Promise.race([pending, new Promise(function() { })]).then(function(value) { first = value; });#settle(function() { return 1; });#first()', VALUE_SEPARATOR)]
    [TestCase('LocalOfAsyncFunctionAtAwait', 'var ran = 0; (async function() { var local = function() { return 1; }; await pending; ran = local(); })();#settle(0);#ran', VALUE_SEPARATOR)]
    procedure CollectGarbage_ReactionOfPendingPromise_StillRuns(const Subscription: string; const Settlement: string; const Expression: string);

    [Test]
    procedure CollectGarbage_FunctionCreatedByHostCallOfEarlierScript_StaysCallable;

    [Test]
    procedure CollectGarbage_JobQueuedByHostCall_StillRuns;

    [Test]
    procedure CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalled;

    [Test]
    procedure CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalledByScript;

    [Test]
    procedure CollectGarbage_SuspendedGeneratorHeldByHost_RaisesTypeErrorWhenResumed;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_KeepsLocalsOfCallers;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_KeepsTheRunningScript;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_LeavesHeldFunctionCallableUntilTheNextRun;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_CollectsWhenTheNextRunStarts;

    [Test]
    procedure CollectGarbage_CalledByScriptThatThrows_CollectsWhenTheNextRunStarts;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_CollectsWhenPendingJobsRun;

    [Test]
    procedure CollectGarbage_CalledByRunningScript_CollectsBeforeTheNextRun;

    [Test]
    procedure CollectGarbage_UnreachableBoundFunctions_AreReclaimed;
  end;

implementation

const
  EXECUTIONS_TO_WARM_UP = 200;
  EXECUTIONS_TO_MEASURE = 4000;
  MAX_HEAP_GROWTH_BYTES = 512 * 1024;
  COLLECT_FUNCTION = 'collect';
  STEP_SEPARATOR = '|';
  CALLABLE_RESULT: Double = 1;
  UNREACHABLE_FUNCTION_SCRIPT = '(function() { return 1; })';
  COLLECTING_SCRIPT = 'collect();';
  IDLE_SCRIPT = '0';
  PENDING_PROMISE_SCRIPT = 'var settle; var fail; var pending = new Promise(function(resolve, reject) { settle = resolve; fail = reject; });';
  HELD_NAME = 'held';
  NEXT_METHOD = 'next';
  HEAP_GROWTH_FORMAT = 'Heap grew by %d bytes';

{ TGarbageCollectionTests }

procedure TGarbageCollectionTests.RegisterCollectFunction;
begin
  FEngine.RegisterFunction(COLLECT_FUNCTION,
    function(const This: IJSObject; const Args: TArray<TJSValue>): TJSValue
    begin
      FEngine.CollectGarbage;
      Result := TJSValue.CreateUndefined;
    end);
end;

function TGarbageCollectionTests.HoldUnreachableFunction: IJSFunction;
begin
  const Held = FEngine.Execute(UNREACHABLE_FUNCTION_SCRIPT);

  Assert.IsTrue(Held.TryGetFunction(Result));
end;

procedure TGarbageCollectionTests.AssertRaisesTypeErrorWhenCalled(const Held: IJSFunction);
begin
  Assert.WillRaise(
    procedure
    begin
      Held.Call(nil, []);
    end,
    EJSTypeError);
end;

procedure TGarbageCollectionTests.WarmUp(const Script: string);
begin
  for var Run := 1 to EXECUTIONS_TO_WARM_UP do
  begin
    FEngine.Execute(Script);
  end;

  FEngine.CollectGarbage;
end;

function TGarbageCollectionTests.MeasureHeapGrowth(const Script: string): Int64;
begin
  WarmUp(Script);

  const Before = TJSTestSupport.AllocatedBytes;
  for var Run := 1 to EXECUTIONS_TO_MEASURE do
  begin
    FEngine.Execute(Script);
  end;

  Result := TJSTestSupport.AllocatedBytes - Before;
end;

function TGarbageCollectionTests.MeasureHeapGrowthWithCollections(const Script: string): Int64;
begin
  WarmUp(Script);

  const Before = TJSTestSupport.AllocatedBytes;
  for var Run := 1 to EXECUTIONS_TO_MEASURE do
  begin
    FEngine.Execute(Script);
    FEngine.CollectGarbage;
  end;

  Result := TJSTestSupport.AllocatedBytes - Before;
end;

procedure TGarbageCollectionTests.AssertHeapStaysBounded(const Growth: Int64);
begin
  const Failure = Format(HEAP_GROWTH_FORMAT, [Growth]);

  Assert.IsTrue(Growth < MAX_HEAP_GROWTH_BYTES, Failure);
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionReachableFromGlobal_StaysCallable(const Steps: string; const Expression: string);
begin
  const Scripts = Steps.Split([STEP_SEPARATOR]);
  for var Script in Scripts do
  begin
    FEngine.Execute(Script);
  end;

  FEngine.CollectGarbage;
  const Actual: Double = EvaluateNumber(Expression);

  Assert.AreEqual(CALLABLE_RESULT, Actual, Expression);
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionHeldByHostAndReachableThrough_StaysCallable(const Script: string);
begin
  const Held = FEngine.Execute(Script);
  var HeldFunction: IJSFunction;
  Assert.IsTrue(Held.TryGetFunction(HeldFunction));

  FEngine.CollectGarbage;
  const Actual = HeldFunction.Call(nil, []);

  const Returned: Double = Actual.ToNumber;
  Assert.AreEqual(CALLABLE_RESULT, Returned, Script);
end;

procedure TGarbageCollectionTests.CollectGarbage_ReactionOfPendingPromise_StillRuns(const Subscription: string; const Settlement: string; const Expression: string);
begin
  FEngine.Execute(PENDING_PROMISE_SCRIPT);
  FEngine.Execute(Subscription);
  FEngine.CollectGarbage;

  FEngine.Execute(Settlement);
  const Actual: Double = EvaluateNumber(Expression);

  Assert.AreEqual(CALLABLE_RESULT, Actual, Subscription);
end;

procedure TGarbageCollectionTests.CollectGarbage_FunctionCreatedByHostCallOfEarlierScript_StaysCallable;
begin
  const Make = FEngine.Execute('var made; (function() { made = function() { return 1; }; })');
  var MakeFunction: IJSFunction;
  Assert.IsTrue(Make.TryGetFunction(MakeFunction));
  MakeFunction.Call(nil, []);
  MakeFunction := nil;

  FEngine.CollectGarbage;
  const Actual: Double = EvaluateNumber('made()');

  Assert.AreEqual(CALLABLE_RESULT, Actual);
end;

procedure TGarbageCollectionTests.CollectGarbage_JobQueuedByHostCall_StillRuns;
begin
  const Queue = FEngine.Execute('var ran = 0; (function() { Promise.resolve().then(function() { ran = 1; }); })');
  var QueueFunction: IJSFunction;
  Assert.IsTrue(Queue.TryGetFunction(QueueFunction));
  QueueFunction.Call(nil, []);
  QueueFunction := nil;

  FEngine.CollectGarbage;
  FEngine.RunPendingJobs;
  const Actual: Double = EvaluateNumber('ran');

  Assert.AreEqual(CALLABLE_RESULT, Actual);
end;

procedure TGarbageCollectionTests.CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalled;
begin
  const Held = HoldUnreachableFunction;

  FEngine.CollectGarbage;

  AssertRaisesTypeErrorWhenCalled(Held);
end;

procedure TGarbageCollectionTests.CollectGarbage_UnreachableFunctionHeldByHost_RaisesTypeErrorWhenCalledByScript;
begin
  const Held = HoldUnreachableFunction;
  const HeldValue = TJSValue.CreateObject(Held);
  FEngine.CollectGarbage;
  FEngine.SetVariable(HELD_NAME, HeldValue);

  const ErrorName = ErrorNameOf('held()');

  Assert.AreEqual('TypeError', ErrorName);
end;

procedure TGarbageCollectionTests.CollectGarbage_SuspendedGeneratorHeldByHost_RaisesTypeErrorWhenResumed;
begin
  const Held = FEngine.Execute('(function*() { yield 1; yield 2; })()');
  const Generator = Held.ToObject;
  const Next = Generator.GetProperty(NEXT_METHOD);
  var NextFunction: IJSFunction;
  Assert.IsTrue(Next.TryGetFunction(NextFunction));
  NextFunction.Call(Generator, []);

  FEngine.CollectGarbage;

  Assert.WillRaise(
    procedure
    begin
      NextFunction.Call(Generator, []);
    end,
    EJSTypeError);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_KeepsLocalsOfCallers;
begin
  RegisterCollectFunction;

  const Actual = FEngine.Execute('function inner() { collect(); }' +
                                 'function outer() { var local = function() { return 1; }; inner(); return local(); }' +
                                 'outer()');

  const Returned: Double = Actual.ToNumber;
  Assert.AreEqual(CALLABLE_RESULT, Returned);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_KeepsTheRunningScript;
begin
  RegisterCollectFunction;

  const Actual = FEngine.Execute('collect(); (function() { return 1; })()');

  const Returned: Double = Actual.ToNumber;
  Assert.AreEqual(CALLABLE_RESULT, Returned);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_LeavesHeldFunctionCallableUntilTheNextRun;
begin
  RegisterCollectFunction;
  const Held = HoldUnreachableFunction;

  FEngine.Execute(COLLECTING_SCRIPT);
  const Actual = Held.Call(nil, []);

  const Returned: Double = Actual.ToNumber;
  Assert.AreEqual(CALLABLE_RESULT, Returned);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_CollectsWhenTheNextRunStarts;
begin
  RegisterCollectFunction;
  const Held = HoldUnreachableFunction;
  FEngine.Execute(COLLECTING_SCRIPT);

  FEngine.Execute(IDLE_SCRIPT);

  AssertRaisesTypeErrorWhenCalled(Held);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByScriptThatThrows_CollectsWhenTheNextRunStarts;
begin
  RegisterCollectFunction;
  const Held = HoldUnreachableFunction;
  Assert.WillRaise(
    procedure
    begin
      FEngine.Execute('collect(); throw new Error("stopped");');
    end);

  FEngine.Execute(IDLE_SCRIPT);

  AssertRaisesTypeErrorWhenCalled(Held);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_CollectsWhenPendingJobsRun;
begin
  RegisterCollectFunction;
  const Held = HoldUnreachableFunction;
  FEngine.Execute(COLLECTING_SCRIPT);

  FEngine.RunPendingJobs;

  AssertRaisesTypeErrorWhenCalled(Held);
end;

procedure TGarbageCollectionTests.CollectGarbage_CalledByRunningScript_CollectsBeforeTheNextRun;
begin
  RegisterCollectFunction;
  const Script = 'function make(n) { var f = function() { return n * 2; }; return f(); } make(21); collect();';

  const Growth = MeasureHeapGrowth(Script);

  AssertHeapStaysBounded(Growth);
end;

procedure TGarbageCollectionTests.CollectGarbage_UnreachableBoundFunctions_AreReclaimed;
begin
  const Script = 'var bound = function() { return 1; }.bind({ payload: [1, 2, 3] }); bound = null;';

  const Growth = MeasureHeapGrowthWithCollections(Script);

  AssertHeapStaysBounded(Growth);
end;

end.
