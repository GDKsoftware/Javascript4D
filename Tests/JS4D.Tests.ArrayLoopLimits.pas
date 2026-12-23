unit JS4D.Tests.ArrayLoopLimits;

{$SCOPEDENUMS ON}

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  JS4D.ArrayObject,
  JS4D.Errors,
  JS4D.Types,
  JS4D.Tests.Support;

type
  [TestFixture]
  TArrayLoopStepBudgetTests = class(TJSEngineTestCase)
  private
    procedure AssertStopsAtStepBudget(const Script: string);
    procedure AssertMethodStopsAtStepBudget(const MethodName: string; const Arguments: string);
    procedure AssertUnlimitedMethodStopsAtStepBudget(const MethodName: string; const Arguments: string);

  public
    [Test]
    procedure IndexOf_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure LastIndexOf_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure Includes_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure ForEach_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure Map_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure Filter_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure Some_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure Every_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure Find_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure FindIndex_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure Reduce_LargeArrayLikeWithoutInitialValue_StopsAtStepBudget;

    [Test]
    procedure Reduce_LargeArrayLikeWithInitialValue_StopsAtStepBudget;

    [Test]
    procedure ReduceRight_LargeArrayLikeWithoutInitialValue_StopsAtStepBudget;

    [Test]
    procedure ReduceRight_LargeArrayLikeWithInitialValue_StopsAtStepBudget;

    [Test]
    procedure Flat_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure FlatMap_LargeArrayLikeWithoutElements_StopsAtStepBudget;

    [Test]
    procedure ArrayFrom_LargeArrayLike_StopsAtStepBudget;

    [Test]
    procedure Reverse_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure Shift_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure Unshift_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure Splice_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure CopyWithin_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure Sort_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure Join_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;

    [Test]
    procedure TypedArrayIndexOf_LargeArray_StopsAtStepBudget;

    [Test]
    procedure TypedArrayLastIndexOf_LargeArray_StopsAtStepBudget;

    [Test]
    procedure TypedArrayIncludes_LargeArray_StopsAtStepBudget;

    [Test]
    procedure TypedArrayJoin_LargeArray_StopsAtStepBudget;

    [Test]
    procedure IndexOf_ArrayWithinStepBudget_FindsTheElement;

    [Test]
    procedure ForEach_ArrayWithinStepBudget_VisitsEveryElement;

    [Test]
    procedure IndexOf_ThousandElements_CountsAStepForEachElement;
  end;

  [TestFixture]
  TArrayResultLimitTests = class(TJSEngineTestCase)
  private
    procedure AssertExceedsArrayLimit(const Script: string);
    procedure AssertLengthWithinArrayLimit(const Script: string);
    procedure AssertTypedArrayKeysExceedArrayLimit(const Script: string);
    procedure ShareHostArray;
    procedure AssertRefusedWithoutChange(const SetupScript: string; const RefusedScript: string);

  public
    [Test]
    procedure Map_ArrayLikeOneOverLimit_RaisesAllocationLimit;

    [Test]
    procedure Map_ArrayLikeExactlyAtLimit_ReturnsEveryElement;

    [Test]
    procedure Filter_KeepingOneOverLimit_RaisesAllocationLimit;

    [Test]
    procedure Filter_KeepingExactlyTheLimit_ReturnsEveryElement;

    [Test]
    procedure Push_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;

    [Test]
    procedure Push_OntoArrayWithHoleBelowLimit_AppendsTheElement;

    [Test]
    procedure Push_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;

    [Test]
    procedure Push_SeveralOntoArrayWithHoleUpToLimit_AppendsEveryElement;

    [Test]
    procedure Unshift_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;

    [Test]
    procedure Unshift_SeveralOntoArrayWithHoleUpToLimit_PrependsEveryElement;

    [Test]
    procedure Splice_InsertingSeveralIntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;

    [Test]
    procedure Splice_InsertingSeveralIntoArrayWithHoleUpToLimit_InsertsEveryElement;

    [Test]
    procedure Unshift_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;

    [Test]
    procedure Splice_InsertingIntoArrayWithHoleAtLimit_RaisesAllocationLimit;

    [Test]
    procedure RestElement_IteratorOneOverLimit_RaisesAllocationLimit;

    [Test]
    procedure RestElement_IteratorExactlyAtLimit_CollectsEveryValue;

    [Test]
    procedure TypedArray_FromIteratorOneOverLimit_RaisesAllocationLimit;

    [Test]
    procedure TypedArray_FromIteratorExactlyAtLimit_CopiesEveryValue;

    [Test]
    procedure ObjectKeys_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;

    [Test]
    procedure ObjectValues_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectEntries_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;

    [Test]
    procedure GetOwnPropertyNames_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ReflectOwnKeys_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ReflectOwnKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;

    [Test]
    procedure ReflectSet_ArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure ReflectSet_LastArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure ObjectAssign_ArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectAssign_LastArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure ObjectKeys_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectKeys_TypedArrayExactlyAtLimit_ReturnsEveryIndex;

    [Test]
    procedure ObjectEntries_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ReflectOwnKeys_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ForIn_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectSpread_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ObjectAssign_TypedArraySourceOverLimit_RaisesAllocationLimit;

    [Test]
    procedure JsonStringify_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure JsonParseReviver_TypedArrayOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ProxySet_ArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure ProxySet_LastArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure ProxySet_ArrayLengthOverLimit_RaisesAllocationLimit;

    [Test]
    procedure ProxyDefineProperty_ArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure ProxyDefineProperty_LastArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure WithScope_ArrayLengthOverLimit_RaisesAllocationLimit;

    [Test]
    procedure WithScope_ArrayLengthExactlyAtLimit_ResizesTheArray;

    [Test]
    procedure IndexAssignment_FarBeyondLimit_RaisesAllocationLimit;

    [Test]
    procedure DefineProperty_IndexFarBeyondLimit_RaisesAllocationLimit;

    [Test]
    procedure IndexAssignment_FarIndexWithoutArrayLimit_ExtendsTheLength;

    [Test]
    procedure IndexAssignment_ArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure IndexAssignment_LastArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure Push_OntoFullArray_RaisesAllocationLimit;

    [Test]
    procedure Push_UpToTheLimit_AppendsEveryElement;

    [Test]
    procedure IndexAssignment_HostArrayIndexAtLimit_RaisesAllocationLimit;

    [Test]
    procedure IndexAssignment_LastHostArrayIndexWithinLimit_StoresTheElement;

    [Test]
    procedure JsonParse_ArrayOverLimit_ReturnsEveryElement;

    [Test]
    procedure Push_OntoParsedArrayOverLimit_RaisesAllocationLimit;
  end;

implementation

const
  LoopStepBudget = 5000;
  GenerousStepBudget = 1000000;
  NoArrayLimit = 0;
  // Far more rounds than the budget allows, yet few enough to finish when a loop would not count its rounds.
  LargeLength = 20000000;
  LargeResultLength = 1000000;
  SmallArrayLength = 10;
  OneOverSmallArrayLength = SmallArrayLength + 1;
  ThousandElements = 1000;
  ArrayLikeCallFormat = 'Array.prototype.%s.call({ length: %d }%s);';
  IgnoringCallback = ', function () { }';
  RejectingCallback = ', function () { return false; }';
  AccumulatingCallback = ', function (total) { return total; }';
  AccumulatingCallbackWithInitialValue = ', function (total) { return total; }, 0';
  SearchedValue = ', 1';
  FromSecondElementToFirst = ', 0, 1';
  RemovingFirstElement = ', 0, 1';
  NoArguments = '';
  ArrayFromFormat = 'Array.from({ length: %d });';
  TypedArrayCallFormat = 'new Uint8Array(%d).%s;';
  ThousandElementsScript = 'var items = []; for (var i = 0; i < 1000; i++) { items.push(i); }';
  MissingElementSearchScript = 'items.indexOf(-1);';
  IndexedArrayLikeFormat = 'var source = { length: %0:d }; for (var i = 0; i < %0:d; i++) { source[i] = i; } ';
  KeepEverythingScript = 'Array.prototype.filter.call(source, function () { return true; })';
  MapArrayLikeFormat = 'Array.prototype.map.call({ length: %d }, function (element) { return element; })';
  HoleAtLimitScript = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]; delete items[0]; ';
  HoleBelowLimitScript = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9]; delete items[0]; ';
  TrailingHoleBelowLimitScript = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9]; delete items[8]; ';
  TrailingHoleWithRoomScript = 'var items = [1, 2, 3, 4, 5, 6, 7, 8]; delete items[7]; ';
  LengthAndElementsScript = 'items.length + '':'' + items.join()';
  CountingIteratorFormat = 'function* count() { for (var i = 0; i < %d; i++) { yield i; } } ';
  KeyedObjectFormat = 'var source = {}; for (var i = 0; i < %d; i++) { source[''key'' + i] = i; } ';
  TypedArrayFormat = 'var bytes = new Uint8Array(%d);';
  HostArrayName = 'shared';
  ProxiedArrayScript = 'var items = []; var proxied = new Proxy(items, {}); ';
  FarIndex = 4000000000;
  FarIndexAssignmentScript = 'var items = []; items[4000000000] = 1; ';
  FullArrayScript = 'var items = []; for (var i = 0; i < 10; i++) { items.push(i); } ';
  ParsedArrayOverLimitScript = 'var parsed = JSON.parse(''[1,2,3,4,5,6,7,8,9,10,11]''); ';
  RevivedTypedArrayScript =
    'JSON.parse(''{"first":1,"second":2}'', function (key, value) { if (key === ''first'') { this.second = bytes; } return value; });';

{ TArrayLoopStepBudgetTests }

procedure TArrayLoopStepBudgetTests.AssertStopsAtStepBudget(const Script: string);
begin
  FEngine.StepBudget := LoopStepBudget;

  Assert.WillRaise(
    procedure
    begin
      FEngine.Execute(Script);
    end,
    EJSStepBudgetExceeded,
    Script);
end;

procedure TArrayLoopStepBudgetTests.AssertMethodStopsAtStepBudget(const MethodName: string; const Arguments: string);
begin
  const Script = Format(ArrayLikeCallFormat, [MethodName, LargeLength, Arguments]);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.AssertUnlimitedMethodStopsAtStepBudget(const MethodName: string; const Arguments: string);
begin
  FEngine.MaxArrayLength := NoArrayLimit;

  AssertMethodStopsAtStepBudget(MethodName, Arguments);
end;

procedure TArrayLoopStepBudgetTests.IndexOf_LargeArrayLike_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('indexOf', SearchedValue);
end;

procedure TArrayLoopStepBudgetTests.LastIndexOf_LargeArrayLike_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('lastIndexOf', SearchedValue);
end;

procedure TArrayLoopStepBudgetTests.Includes_LargeArrayLike_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('includes', SearchedValue);
end;

procedure TArrayLoopStepBudgetTests.ForEach_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('forEach', IgnoringCallback);
end;

procedure TArrayLoopStepBudgetTests.Map_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  const Script = Format(ArrayLikeCallFormat, ['map', LargeResultLength, IgnoringCallback]);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.Filter_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('filter', IgnoringCallback);
end;

procedure TArrayLoopStepBudgetTests.Some_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('some', IgnoringCallback);
end;

procedure TArrayLoopStepBudgetTests.Every_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('every', IgnoringCallback);
end;

procedure TArrayLoopStepBudgetTests.Find_LargeArrayLike_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('find', RejectingCallback);
end;

procedure TArrayLoopStepBudgetTests.FindIndex_LargeArrayLike_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('findIndex', RejectingCallback);
end;

procedure TArrayLoopStepBudgetTests.Reduce_LargeArrayLikeWithoutInitialValue_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('reduce', AccumulatingCallback);
end;

procedure TArrayLoopStepBudgetTests.Reduce_LargeArrayLikeWithInitialValue_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('reduce', AccumulatingCallbackWithInitialValue);
end;

procedure TArrayLoopStepBudgetTests.ReduceRight_LargeArrayLikeWithoutInitialValue_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('reduceRight', AccumulatingCallback);
end;

procedure TArrayLoopStepBudgetTests.ReduceRight_LargeArrayLikeWithInitialValue_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('reduceRight', AccumulatingCallbackWithInitialValue);
end;

procedure TArrayLoopStepBudgetTests.Flat_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('flat', NoArguments);
end;

procedure TArrayLoopStepBudgetTests.FlatMap_LargeArrayLikeWithoutElements_StopsAtStepBudget;
begin
  AssertMethodStopsAtStepBudget('flatMap', IgnoringCallback);
end;

procedure TArrayLoopStepBudgetTests.ArrayFrom_LargeArrayLike_StopsAtStepBudget;
begin
  const Script = Format(ArrayFromFormat, [LargeResultLength]);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.Reverse_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('reverse', NoArguments);
end;

procedure TArrayLoopStepBudgetTests.Shift_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('shift', NoArguments);
end;

procedure TArrayLoopStepBudgetTests.Unshift_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('unshift', SearchedValue);
end;

procedure TArrayLoopStepBudgetTests.Splice_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('splice', RemovingFirstElement);
end;

procedure TArrayLoopStepBudgetTests.CopyWithin_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('copyWithin', FromSecondElementToFirst);
end;

procedure TArrayLoopStepBudgetTests.Sort_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('sort', NoArguments);
end;

procedure TArrayLoopStepBudgetTests.Join_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget;
begin
  AssertUnlimitedMethodStopsAtStepBudget('join', NoArguments);
end;

procedure TArrayLoopStepBudgetTests.TypedArrayIndexOf_LargeArray_StopsAtStepBudget;
begin
  const Script = Format(TypedArrayCallFormat, [LargeResultLength, 'indexOf(1)']);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.TypedArrayLastIndexOf_LargeArray_StopsAtStepBudget;
begin
  const Script = Format(TypedArrayCallFormat, [LargeResultLength, 'lastIndexOf(1)']);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.TypedArrayIncludes_LargeArray_StopsAtStepBudget;
begin
  const Script = Format(TypedArrayCallFormat, [LargeResultLength, 'includes(1)']);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.TypedArrayJoin_LargeArray_StopsAtStepBudget;
begin
  const Script = Format(TypedArrayCallFormat, [LargeResultLength, 'join()']);

  AssertStopsAtStepBudget(Script);
end;

procedure TArrayLoopStepBudgetTests.IndexOf_ArrayWithinStepBudget_FindsTheElement;
begin
  FEngine.StepBudget := LoopStepBudget;

  const Position: Double = EvaluateNumber('[5, 6, 7, 8].indexOf(7)');

  Assert.AreEqual(Double(2), Position, 'A search that stays inside the budget must find the element');
end;

procedure TArrayLoopStepBudgetTests.ForEach_ArrayWithinStepBudget_VisitsEveryElement;
begin
  FEngine.StepBudget := LoopStepBudget;

  const Total: Double = EvaluateNumber('var total = 0; [1, 2, 3, 4].forEach(function (element) { total += element; }); total');

  Assert.AreEqual(Double(10), Total, 'A loop that stays inside the budget must visit every element');
end;

procedure TArrayLoopStepBudgetTests.IndexOf_ThousandElements_CountsAStepForEachElement;
begin
  FEngine.StepBudget := GenerousStepBudget;
  FEngine.Execute(ThousandElementsScript);

  FEngine.Execute(MissingElementSearchScript);

  const Steps = FEngine.StepCount;
  const Failure = Format('A search over %d elements must count at least %d steps, counted %d', [ThousandElements, ThousandElements, Steps]);
  Assert.IsTrue(Steps >= ThousandElements, Failure);
end;

{ TArrayResultLimitTests }

procedure TArrayResultLimitTests.AssertExceedsArrayLimit(const Script: string);
begin
  FEngine.MaxArrayLength := SmallArrayLength;

  Assert.WillRaise(
    procedure
    begin
      FEngine.Execute(Script);
    end,
    EJSAllocationLimitExceeded,
    Script);
end;

procedure TArrayResultLimitTests.AssertLengthWithinArrayLimit(const Script: string);
begin
  FEngine.MaxArrayLength := SmallArrayLength;

  const Count: Double = EvaluateNumber(Script);

  Assert.AreEqual(Double(SmallArrayLength), Count, Script);
end;

procedure TArrayResultLimitTests.AssertTypedArrayKeysExceedArrayLimit(const Script: string);
begin
  const TypedArrayScript = Format(TypedArrayFormat, [OneOverSmallArrayLength]);
  FEngine.Execute(TypedArrayScript);

  AssertExceedsArrayLimit(Script);
end;

procedure TArrayResultLimitTests.ShareHostArray;
begin
  const HostArray: IJSArray = TJSArray.Create;
  const HostValue = TJSValue.CreateObject(HostArray);

  FEngine.SetVariable(HostArrayName, HostValue);
end;

procedure TArrayResultLimitTests.Map_ArrayLikeOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(MapArrayLikeFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script);
end;

procedure TArrayResultLimitTests.Map_ArrayLikeExactlyAtLimit_ReturnsEveryElement;
begin
  const Script = Format(MapArrayLikeFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + '.length');
end;

procedure TArrayResultLimitTests.Filter_KeepingOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(IndexedArrayLikeFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + KeepEverythingScript);
end;

procedure TArrayResultLimitTests.Filter_KeepingExactlyTheLimit_ReturnsEveryElement;
begin
  const Script = Format(IndexedArrayLikeFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + KeepEverythingScript + '.length');
end;

procedure TArrayResultLimitTests.Push_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HoleAtLimitScript + 'items.push(11);');
end;

procedure TArrayResultLimitTests.Push_OntoArrayWithHoleBelowLimit_AppendsTheElement;
begin
  AssertLengthWithinArrayLimit(HoleBelowLimitScript + 'items.push(10); items.length');
end;

procedure TArrayResultLimitTests.AssertRefusedWithoutChange(const SetupScript: string; const RefusedScript: string);
begin
  FEngine.MaxArrayLength := SmallArrayLength;
  FEngine.Execute(SetupScript);
  const Before = EvaluateText(LengthAndElementsScript);

  AssertExceedsArrayLimit(RefusedScript);

  const After = EvaluateText(LengthAndElementsScript);
  Assert.AreEqual(Before, After, RefusedScript);
end;

procedure TArrayResultLimitTests.Push_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(HoleBelowLimitScript, 'items.push(10, 11);');
end;

procedure TArrayResultLimitTests.Unshift_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(TrailingHoleBelowLimitScript, 'items.unshift(0, 0);');
end;

procedure TArrayResultLimitTests.Unshift_SeveralOntoArrayWithHoleUpToLimit_PrependsEveryElement;
begin
  AssertLengthWithinArrayLimit(TrailingHoleWithRoomScript + 'items.unshift(0, 0); items.length');
end;

procedure TArrayResultLimitTests.Splice_InsertingSeveralIntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(TrailingHoleBelowLimitScript, 'items.splice(0, 0, 0, 0);');
end;

procedure TArrayResultLimitTests.Splice_InsertingSeveralIntoArrayWithHoleUpToLimit_InsertsEveryElement;
begin
  AssertLengthWithinArrayLimit(TrailingHoleWithRoomScript + 'items.splice(0, 0, 0, 0); items.length');
end;

procedure TArrayResultLimitTests.Push_SeveralOntoArrayWithHoleUpToLimit_AppendsEveryElement;
begin
  AssertLengthWithinArrayLimit('var items = [1, 2, 3, 4, 5, 6, 7, 8]; delete items[0]; items.push(9, 10); items.length');
end;

procedure TArrayResultLimitTests.Unshift_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HoleAtLimitScript + 'items.unshift(0);');
end;

procedure TArrayResultLimitTests.Splice_InsertingIntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HoleAtLimitScript + 'items.splice(1, 0, 0);');
end;

procedure TArrayResultLimitTests.RestElement_IteratorOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(CountingIteratorFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'var [...rest] = count();');
end;

procedure TArrayResultLimitTests.RestElement_IteratorExactlyAtLimit_CollectsEveryValue;
begin
  const Script = Format(CountingIteratorFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + 'var [...rest] = count(); rest.length');
end;

procedure TArrayResultLimitTests.TypedArray_FromIteratorOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(CountingIteratorFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'new Uint8Array(count());');
end;

procedure TArrayResultLimitTests.TypedArray_FromIteratorExactlyAtLimit_CopiesEveryValue;
begin
  const Script = Format(CountingIteratorFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + 'new Uint8Array(count()).length');
end;

procedure TArrayResultLimitTests.ObjectKeys_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(KeyedObjectFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'Object.keys(source);');
end;

procedure TArrayResultLimitTests.ObjectKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;
begin
  const Script = Format(KeyedObjectFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + 'Object.keys(source).length');
end;

procedure TArrayResultLimitTests.ObjectValues_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(KeyedObjectFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'Object.values(source);');
end;

procedure TArrayResultLimitTests.ObjectEntries_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(KeyedObjectFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'Object.entries(source);');
end;

procedure TArrayResultLimitTests.GetOwnPropertyNames_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(KeyedObjectFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'Object.getOwnPropertyNames(source);');
end;

procedure TArrayResultLimitTests.ReflectOwnKeys_ObjectWithOneKeyOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(KeyedObjectFormat, [OneOverSmallArrayLength]);

  AssertExceedsArrayLimit(Script + 'Reflect.ownKeys(source);');
end;

procedure TArrayResultLimitTests.ReflectOwnKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;
begin
  const Script = Format(KeyedObjectFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + 'Reflect.ownKeys(source).length');
end;

procedure TArrayResultLimitTests.ReflectSet_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('var items = []; Reflect.set(items, 10, 1);');
end;

procedure TArrayResultLimitTests.ReflectSet_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit('var items = []; Reflect.set(items, 9, 1); items.length');
end;

procedure TArrayResultLimitTests.ObjectAssign_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('Object.assign([], { 10: 1 });');
end;

procedure TArrayResultLimitTests.ObjectAssign_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit('Object.assign([], { 9: 1 }).length');
end;

procedure TArrayResultLimitTests.ObjectKeys_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('Object.keys(bytes);');
end;

procedure TArrayResultLimitTests.ObjectKeys_TypedArrayExactlyAtLimit_ReturnsEveryIndex;
begin
  const Script = Format(TypedArrayFormat, [SmallArrayLength]);

  AssertLengthWithinArrayLimit(Script + ' Object.keys(bytes).length');
end;

procedure TArrayResultLimitTests.ObjectEntries_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('Object.entries(bytes);');
end;

procedure TArrayResultLimitTests.ReflectOwnKeys_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('Reflect.ownKeys(bytes);');
end;

procedure TArrayResultLimitTests.ForIn_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('for (var index in bytes) { }');
end;

procedure TArrayResultLimitTests.ObjectSpread_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('var copy = { ...bytes };');
end;

procedure TArrayResultLimitTests.ObjectAssign_TypedArraySourceOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('Object.assign({}, bytes);');
end;

procedure TArrayResultLimitTests.JsonStringify_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit('JSON.stringify(bytes);');
end;

procedure TArrayResultLimitTests.JsonParseReviver_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit(RevivedTypedArrayScript);
end;

procedure TArrayResultLimitTests.ProxySet_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(ProxiedArrayScript + 'proxied[10] = 1;');
end;

procedure TArrayResultLimitTests.ProxySet_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit(ProxiedArrayScript + 'proxied[9] = 1; items.length');
end;

procedure TArrayResultLimitTests.ProxySet_ArrayLengthOverLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(ProxiedArrayScript + 'proxied.length = 11;');
end;

procedure TArrayResultLimitTests.ProxyDefineProperty_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(ProxiedArrayScript + 'Object.defineProperty(proxied, 10, { value: 1 });');
end;

procedure TArrayResultLimitTests.ProxyDefineProperty_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit(ProxiedArrayScript + 'Object.defineProperty(proxied, 9, { value: 1 }); items.length');
end;

procedure TArrayResultLimitTests.WithScope_ArrayLengthOverLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('var items = []; with (items) { length = 11; }');
end;

procedure TArrayResultLimitTests.WithScope_ArrayLengthExactlyAtLimit_ResizesTheArray;
begin
  AssertLengthWithinArrayLimit('var items = []; with (items) { length = 10; } items.length');
end;

procedure TArrayResultLimitTests.IndexAssignment_FarBeyondLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(FarIndexAssignmentScript);
end;

procedure TArrayResultLimitTests.DefineProperty_IndexFarBeyondLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('Object.defineProperty([], 4000000000, { value: 1 });');
end;

procedure TArrayResultLimitTests.IndexAssignment_FarIndexWithoutArrayLimit_ExtendsTheLength;
begin
  FEngine.MaxArrayLength := NoArrayLimit;

  const Count: Double = EvaluateNumber(FarIndexAssignmentScript + 'items.length');

  const ExpectedLength: Double = FarIndex + 1;
  Assert.AreEqual(ExpectedLength, Count);
end;

procedure TArrayResultLimitTests.IndexAssignment_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('var items = []; items[10] = 1;');
end;

procedure TArrayResultLimitTests.IndexAssignment_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit('var items = []; items[9] = 1; items.length');
end;

procedure TArrayResultLimitTests.Push_OntoFullArray_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(FullArrayScript + 'items.push(10);');
end;

procedure TArrayResultLimitTests.Push_UpToTheLimit_AppendsEveryElement;
begin
  AssertLengthWithinArrayLimit(FullArrayScript + 'items.length');
end;

procedure TArrayResultLimitTests.IndexAssignment_HostArrayIndexAtLimit_RaisesAllocationLimit;
begin
  ShareHostArray;

  AssertExceedsArrayLimit('shared[10] = 1;');
end;

procedure TArrayResultLimitTests.IndexAssignment_LastHostArrayIndexWithinLimit_StoresTheElement;
begin
  ShareHostArray;

  AssertLengthWithinArrayLimit('shared[9] = 1; shared.length');
end;

procedure TArrayResultLimitTests.JsonParse_ArrayOverLimit_ReturnsEveryElement;
begin
  FEngine.MaxArrayLength := SmallArrayLength;

  const Count: Double = EvaluateNumber(ParsedArrayOverLimitScript + 'parsed.length');

  Assert.AreEqual(Double(OneOverSmallArrayLength), Count);
end;

procedure TArrayResultLimitTests.Push_OntoParsedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(ParsedArrayOverLimitScript + 'parsed.push(12);');
end;

end.
