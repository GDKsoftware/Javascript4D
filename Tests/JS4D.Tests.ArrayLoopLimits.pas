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

const
  SCRIPT_SEPARATOR = '#';

type
  [TestFixture]
  TArrayLoopStepBudgetTests = class(TJSEngineTestCase)
  private
    procedure AssertStopsAtStepBudget(const Script: string; const SubjectFormat: string; const SubjectLength: Integer);

  public
    [Test]
    [TestCase('IndexOf', 'Array.prototype.indexOf.call($, 1);', SCRIPT_SEPARATOR)]
    [TestCase('LastIndexOf', 'Array.prototype.lastIndexOf.call($, 1);', SCRIPT_SEPARATOR)]
    [TestCase('Includes', 'Array.prototype.includes.call($, 1);', SCRIPT_SEPARATOR)]
    [TestCase('ForEach', 'Array.prototype.forEach.call($, function () { });', SCRIPT_SEPARATOR)]
    [TestCase('Filter', 'Array.prototype.filter.call($, function () { });', SCRIPT_SEPARATOR)]
    [TestCase('Some', 'Array.prototype.some.call($, function () { });', SCRIPT_SEPARATOR)]
    [TestCase('Every', 'Array.prototype.every.call($, function () { });', SCRIPT_SEPARATOR)]
    [TestCase('Find', 'Array.prototype.find.call($, function () { return false; });', SCRIPT_SEPARATOR)]
    [TestCase('FindIndex', 'Array.prototype.findIndex.call($, function () { return false; });', SCRIPT_SEPARATOR)]
    [TestCase('ReduceWithoutInitialValue', 'Array.prototype.reduce.call($, function (total) { return total; });', SCRIPT_SEPARATOR)]
    [TestCase('ReduceWithInitialValue', 'Array.prototype.reduce.call($, function (total) { return total; }, 0);', SCRIPT_SEPARATOR)]
    [TestCase('ReduceRightWithoutInitialValue', 'Array.prototype.reduceRight.call($, function (total) { return total; });', SCRIPT_SEPARATOR)]
    [TestCase('ReduceRightWithInitialValue', 'Array.prototype.reduceRight.call($, function (total) { return total; }, 0);', SCRIPT_SEPARATOR)]
    [TestCase('Flat', 'Array.prototype.flat.call($);', SCRIPT_SEPARATOR)]
    [TestCase('FlatMap', 'Array.prototype.flatMap.call($, function () { });', SCRIPT_SEPARATOR)]
    procedure ArrayMethod_LargeArrayLike_StopsAtStepBudget(const Script: string);

    [Test]
    [TestCase('Map', 'Array.prototype.map.call($, function () { });', SCRIPT_SEPARATOR)]
    [TestCase('ArrayFrom', 'Array.from($);', SCRIPT_SEPARATOR)]
    procedure ArrayMethod_ArrayLikeOfLargestResultLength_StopsAtStepBudget(const Script: string);

    [Test]
    [TestCase('Reverse', 'Array.prototype.reverse.call($);', SCRIPT_SEPARATOR)]
    [TestCase('Shift', 'Array.prototype.shift.call($);', SCRIPT_SEPARATOR)]
    [TestCase('Unshift', 'Array.prototype.unshift.call($, 1);', SCRIPT_SEPARATOR)]
    [TestCase('Splice', 'Array.prototype.splice.call($, 0, 1);', SCRIPT_SEPARATOR)]
    [TestCase('CopyWithin', 'Array.prototype.copyWithin.call($, 0, 1);', SCRIPT_SEPARATOR)]
    [TestCase('Sort', 'Array.prototype.sort.call($);', SCRIPT_SEPARATOR)]
    [TestCase('Join', 'Array.prototype.join.call($);', SCRIPT_SEPARATOR)]
    procedure ArrayMethod_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget(const Script: string);

    [Test]
    [TestCase('IndexOf', '$.indexOf(1);', SCRIPT_SEPARATOR)]
    [TestCase('LastIndexOf', '$.lastIndexOf(1);', SCRIPT_SEPARATOR)]
    [TestCase('Includes', '$.includes(1);', SCRIPT_SEPARATOR)]
    [TestCase('Join', '$.join();', SCRIPT_SEPARATOR)]
    procedure TypedArrayMethod_LargeArray_StopsAtStepBudget(const Script: string);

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
    [TestCase('ObjectKeys', 'Object.keys(source);', SCRIPT_SEPARATOR)]
    [TestCase('ObjectValues', 'Object.values(source);', SCRIPT_SEPARATOR)]
    [TestCase('ObjectEntries', 'Object.entries(source);', SCRIPT_SEPARATOR)]
    [TestCase('GetOwnPropertyNames', 'Object.getOwnPropertyNames(source);', SCRIPT_SEPARATOR)]
    [TestCase('ReflectOwnKeys', 'Reflect.ownKeys(source);', SCRIPT_SEPARATOR)]
    procedure KeyList_ObjectWithOneKeyOverLimit_RaisesAllocationLimit(const Listing: string);

    [Test]
    procedure ObjectKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;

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
    [TestCase('ObjectKeys', 'Object.keys(bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ObjectEntries', 'Object.entries(bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ReflectOwnKeys', 'Reflect.ownKeys(bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ForIn', 'for (var index in bytes) { }', SCRIPT_SEPARATOR)]
    [TestCase('ObjectSpread', 'var copy = { ...bytes };', SCRIPT_SEPARATOR)]
    [TestCase('ObjectAssign', 'Object.assign({}, bytes);', SCRIPT_SEPARATOR)]
    [TestCase('JsonStringify', 'JSON.stringify(bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ObjectDefineProperties', 'Object.defineProperties({}, bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ObjectCreate', 'Object.create(null, bytes);', SCRIPT_SEPARATOR)]
    [TestCase('ProxyWithoutTrap', 'Object.keys(new Proxy(bytes, {}));', SCRIPT_SEPARATOR)]
    [TestCase('ProxyInsideProxy', 'Reflect.ownKeys(new Proxy(new Proxy(bytes, {}), {}));', SCRIPT_SEPARATOR)]
    [TestCase('ProxyWithOwnKeysTrap', 'Reflect.ownKeys(new Proxy(bytes, { ownKeys: function () { return []; } }));', SCRIPT_SEPARATOR)]
    procedure KeyList_TypedArrayOverLimit_RaisesAllocationLimit(const Listing: string);

    [Test]
    procedure ObjectKeys_TypedArrayExactlyAtLimit_ReturnsEveryIndex;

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

    [Test]
    [TestCase('DefineProperty', 'Object.defineProperty(parsed, 10, { value: 42 }); parsed[10]', SCRIPT_SEPARATOR)]
    [TestCase('DefinePropertyOnHole', 'delete parsed[10]; Object.defineProperty(parsed, 10, { value: 42 }); parsed[10]', SCRIPT_SEPARATOR)]
    [TestCase('AssignmentToHole', 'delete parsed[10]; parsed[10] = 42; parsed[10]', SCRIPT_SEPARATOR)]
    [TestCase('ReflectSetOnHole', 'delete parsed[0]; Reflect.set(parsed, 0, 42); parsed[0]', SCRIPT_SEPARATOR)]
    procedure Store_ExistingIndexOfParsedArrayOverLimit_StoresTheValue(const Statements: string);

    [Test]
    [TestCase('DefineProperty', 'Object.defineProperty(parsed, 11, { value: 42 });', SCRIPT_SEPARATOR)]
    [TestCase('Assignment', 'parsed[11] = 42;', SCRIPT_SEPARATOR)]
    procedure Store_PastTheEndOfParsedArrayOverLimit_RaisesAllocationLimit(const Statements: string);
  end;

implementation

const
  LOOP_STEP_BUDGET = 5000;
  SUBJECT_PLACEHOLDER = '$';
  ARRAY_LIKE_FORMAT = '{ length: %d }';
  TYPED_ARRAY_EXPRESSION_FORMAT = 'new Uint8Array(%d)';
  GENEROUS_STEP_BUDGET = 1000000;
  NO_ARRAY_LIMIT = 0;
  // Far more rounds than the step budget allows.
  LARGE_LENGTH = 20000000;
  // The longest result a method may build stays below the default MaxArrayLength.
  LARGE_RESULT_LENGTH = 1000000;
  STORED_VALUE = 42;
  SMALL_ARRAY_LENGTH = 10;
  ONE_OVER_SMALL_ARRAY_LENGTH = SMALL_ARRAY_LENGTH + 1;
  THOUSAND_ELEMENTS = 1000;
  THOUSAND_ELEMENTS_SCRIPT = 'var items = []; for (var i = 0; i < 1000; i++) { items.push(i); }';
  MISSING_ELEMENT_SEARCH_SCRIPT = 'items.indexOf(-1);';
  INDEXED_ARRAY_LIKE_FORMAT = 'var source = { length: %0:d }; for (var i = 0; i < %0:d; i++) { source[i] = i; } ';
  KEEP_EVERYTHING_SCRIPT = 'Array.prototype.filter.call(source, function () { return true; })';
  MAP_ARRAY_LIKE_FORMAT = 'Array.prototype.map.call({ length: %d }, function (element) { return element; })';
  HOLE_AT_LIMIT_SCRIPT = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]; delete items[0]; ';
  HOLE_BELOW_LIMIT_SCRIPT = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9]; delete items[0]; ';
  TRAILING_HOLE_BELOW_LIMIT_SCRIPT = 'var items = [1, 2, 3, 4, 5, 6, 7, 8, 9]; delete items[8]; ';
  TRAILING_HOLE_WITH_ROOM_SCRIPT = 'var items = [1, 2, 3, 4, 5, 6, 7, 8]; delete items[7]; ';
  LENGTH_AND_ELEMENTS_SCRIPT = 'items.length + '':'' + items.join()';
  COUNTING_ITERATOR_FORMAT = 'function* count() { for (var i = 0; i < %d; i++) { yield i; } } ';
  KEYED_OBJECT_FORMAT = 'var source = {}; for (var i = 0; i < %d; i++) { source[''key'' + i] = i; } ';
  TYPED_ARRAY_FORMAT = 'var bytes = new Uint8Array(%d);';
  HOST_ARRAY_NAME = 'shared';
  PROXIED_ARRAY_SCRIPT = 'var items = []; var proxied = new Proxy(items, {}); ';
  FAR_INDEX = 4000000000;
  FAR_INDEX_ASSIGNMENT_SCRIPT = 'var items = []; items[4000000000] = 1; ';
  FULL_ARRAY_SCRIPT = 'var items = []; for (var i = 0; i < 10; i++) { items.push(i); } ';
  PARSED_ARRAY_OVER_LIMIT_SCRIPT = 'var parsed = JSON.parse(''[1,2,3,4,5,6,7,8,9,10,11]''); ';
  REVIVED_TYPED_ARRAY_SCRIPT =
    'JSON.parse(''{"first":1,"second":2}'', function (key, value) { if (key === ''first'') { this.second = bytes; } return value; });';

{ TArrayLoopStepBudgetTests }

procedure TArrayLoopStepBudgetTests.AssertStopsAtStepBudget(const Script: string; const SubjectFormat: string; const SubjectLength: Integer);
begin
  const Subject = Format(SubjectFormat, [SubjectLength]);
  const SubjectScript = Script.Replace(SUBJECT_PLACEHOLDER, Subject);
  FEngine.StepBudget := LOOP_STEP_BUDGET;

  Assert.WillRaise(
    procedure
    begin
      FEngine.Execute(SubjectScript);
    end,
    EJSStepBudgetExceeded,
    SubjectScript);
end;

procedure TArrayLoopStepBudgetTests.ArrayMethod_LargeArrayLike_StopsAtStepBudget(const Script: string);
begin
  AssertStopsAtStepBudget(Script, ARRAY_LIKE_FORMAT, LARGE_LENGTH);
end;

procedure TArrayLoopStepBudgetTests.ArrayMethod_ArrayLikeOfLargestResultLength_StopsAtStepBudget(const Script: string);
begin
  AssertStopsAtStepBudget(Script, ARRAY_LIKE_FORMAT, LARGE_RESULT_LENGTH);
end;

procedure TArrayLoopStepBudgetTests.ArrayMethod_LargeArrayLikeWithoutArrayLimit_StopsAtStepBudget(const Script: string);
begin
  FEngine.MaxArrayLength := NO_ARRAY_LIMIT;

  AssertStopsAtStepBudget(Script, ARRAY_LIKE_FORMAT, LARGE_LENGTH);
end;

procedure TArrayLoopStepBudgetTests.TypedArrayMethod_LargeArray_StopsAtStepBudget(const Script: string);
begin
  AssertStopsAtStepBudget(Script, TYPED_ARRAY_EXPRESSION_FORMAT, LARGE_RESULT_LENGTH);
end;

procedure TArrayLoopStepBudgetTests.IndexOf_ArrayWithinStepBudget_FindsTheElement;
begin
  FEngine.StepBudget := LOOP_STEP_BUDGET;

  const Position: Double = EvaluateNumber('[5, 6, 7, 8].indexOf(7)');

  Assert.AreEqual(Double(2), Position, 'A search that stays inside the budget must find the element');
end;

procedure TArrayLoopStepBudgetTests.ForEach_ArrayWithinStepBudget_VisitsEveryElement;
begin
  FEngine.StepBudget := LOOP_STEP_BUDGET;

  const Total: Double = EvaluateNumber('var total = 0; [1, 2, 3, 4].forEach(function (element) { total += element; }); total');

  Assert.AreEqual(Double(10), Total, 'A loop that stays inside the budget must visit every element');
end;

procedure TArrayLoopStepBudgetTests.IndexOf_ThousandElements_CountsAStepForEachElement;
begin
  FEngine.StepBudget := GENEROUS_STEP_BUDGET;
  FEngine.Execute(THOUSAND_ELEMENTS_SCRIPT);

  FEngine.Execute(MISSING_ELEMENT_SEARCH_SCRIPT);

  const Steps = FEngine.StepCount;
  const Failure = Format('A search over %d elements must count at least %d steps, counted %d', [THOUSAND_ELEMENTS, THOUSAND_ELEMENTS, Steps]);
  Assert.IsTrue(Steps >= THOUSAND_ELEMENTS, Failure);
end;

{ TArrayResultLimitTests }

procedure TArrayResultLimitTests.AssertExceedsArrayLimit(const Script: string);
begin
  FEngine.MaxArrayLength := SMALL_ARRAY_LENGTH;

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
  FEngine.MaxArrayLength := SMALL_ARRAY_LENGTH;

  const Count: Double = EvaluateNumber(Script);

  Assert.AreEqual(Double(SMALL_ARRAY_LENGTH), Count, Script);
end;

procedure TArrayResultLimitTests.AssertTypedArrayKeysExceedArrayLimit(const Script: string);
begin
  const TypedArrayScript = Format(TYPED_ARRAY_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);
  FEngine.Execute(TypedArrayScript);

  AssertExceedsArrayLimit(Script);
end;

procedure TArrayResultLimitTests.ShareHostArray;
begin
  const HostArray: IJSArray = TJSArray.Create;
  const HostValue = TJSValue.CreateObject(HostArray);

  FEngine.SetVariable(HOST_ARRAY_NAME, HostValue);
end;

procedure TArrayResultLimitTests.Map_ArrayLikeOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(MAP_ARRAY_LIKE_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);

  AssertExceedsArrayLimit(Script);
end;

procedure TArrayResultLimitTests.Map_ArrayLikeExactlyAtLimit_ReturnsEveryElement;
begin
  const Script = Format(MAP_ARRAY_LIKE_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + '.length');
end;

procedure TArrayResultLimitTests.Filter_KeepingOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(INDEXED_ARRAY_LIKE_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);

  AssertExceedsArrayLimit(Script + KEEP_EVERYTHING_SCRIPT);
end;

procedure TArrayResultLimitTests.Filter_KeepingExactlyTheLimit_ReturnsEveryElement;
begin
  const Script = Format(INDEXED_ARRAY_LIKE_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + KEEP_EVERYTHING_SCRIPT + '.length');
end;

procedure TArrayResultLimitTests.Push_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HOLE_AT_LIMIT_SCRIPT + 'items.push(11);');
end;

procedure TArrayResultLimitTests.Push_OntoArrayWithHoleBelowLimit_AppendsTheElement;
begin
  AssertLengthWithinArrayLimit(HOLE_BELOW_LIMIT_SCRIPT + 'items.push(10); items.length');
end;

procedure TArrayResultLimitTests.AssertRefusedWithoutChange(const SetupScript: string; const RefusedScript: string);
begin
  FEngine.MaxArrayLength := SMALL_ARRAY_LENGTH;
  FEngine.Execute(SetupScript);
  const Before = EvaluateText(LENGTH_AND_ELEMENTS_SCRIPT);

  AssertExceedsArrayLimit(RefusedScript);

  const After = EvaluateText(LENGTH_AND_ELEMENTS_SCRIPT);
  Assert.AreEqual(Before, After, RefusedScript);
end;

procedure TArrayResultLimitTests.Push_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(HOLE_BELOW_LIMIT_SCRIPT, 'items.push(10, 11);');
end;

procedure TArrayResultLimitTests.Unshift_SeveralOntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(TRAILING_HOLE_BELOW_LIMIT_SCRIPT, 'items.unshift(0, 0);');
end;

procedure TArrayResultLimitTests.Unshift_SeveralOntoArrayWithHoleUpToLimit_PrependsEveryElement;
begin
  AssertLengthWithinArrayLimit(TRAILING_HOLE_WITH_ROOM_SCRIPT + 'items.unshift(0, 0); items.length');
end;

procedure TArrayResultLimitTests.Splice_InsertingSeveralIntoArrayWithHolePastLimit_LeavesTheArrayUnchanged;
begin
  AssertRefusedWithoutChange(TRAILING_HOLE_BELOW_LIMIT_SCRIPT, 'items.splice(0, 0, 0, 0);');
end;

procedure TArrayResultLimitTests.Splice_InsertingSeveralIntoArrayWithHoleUpToLimit_InsertsEveryElement;
begin
  AssertLengthWithinArrayLimit(TRAILING_HOLE_WITH_ROOM_SCRIPT + 'items.splice(0, 0, 0, 0); items.length');
end;

procedure TArrayResultLimitTests.Push_SeveralOntoArrayWithHoleUpToLimit_AppendsEveryElement;
begin
  AssertLengthWithinArrayLimit('var items = [1, 2, 3, 4, 5, 6, 7, 8]; delete items[0]; items.push(9, 10); items.length');
end;

procedure TArrayResultLimitTests.Unshift_OntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HOLE_AT_LIMIT_SCRIPT + 'items.unshift(0);');
end;

procedure TArrayResultLimitTests.Splice_InsertingIntoArrayWithHoleAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(HOLE_AT_LIMIT_SCRIPT + 'items.splice(1, 0, 0);');
end;

procedure TArrayResultLimitTests.RestElement_IteratorOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(COUNTING_ITERATOR_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);

  AssertExceedsArrayLimit(Script + 'var [...rest] = count();');
end;

procedure TArrayResultLimitTests.RestElement_IteratorExactlyAtLimit_CollectsEveryValue;
begin
  const Script = Format(COUNTING_ITERATOR_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + 'var [...rest] = count(); rest.length');
end;

procedure TArrayResultLimitTests.TypedArray_FromIteratorOneOverLimit_RaisesAllocationLimit;
begin
  const Script = Format(COUNTING_ITERATOR_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);

  AssertExceedsArrayLimit(Script + 'new Uint8Array(count());');
end;

procedure TArrayResultLimitTests.TypedArray_FromIteratorExactlyAtLimit_CopiesEveryValue;
begin
  const Script = Format(COUNTING_ITERATOR_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + 'new Uint8Array(count()).length');
end;

procedure TArrayResultLimitTests.KeyList_ObjectWithOneKeyOverLimit_RaisesAllocationLimit(const Listing: string);
begin
  const Script = Format(KEYED_OBJECT_FORMAT, [ONE_OVER_SMALL_ARRAY_LENGTH]);

  AssertExceedsArrayLimit(Script + Listing);
end;

procedure TArrayResultLimitTests.ObjectKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;
begin
  const Script = Format(KEYED_OBJECT_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + 'Object.keys(source).length');
end;

procedure TArrayResultLimitTests.ReflectOwnKeys_ObjectWithExactlyTheLimit_ReturnsEveryKey;
begin
  const Script = Format(KEYED_OBJECT_FORMAT, [SMALL_ARRAY_LENGTH]);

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

procedure TArrayResultLimitTests.KeyList_TypedArrayOverLimit_RaisesAllocationLimit(const Listing: string);
begin
  AssertTypedArrayKeysExceedArrayLimit(Listing);
end;

procedure TArrayResultLimitTests.ObjectKeys_TypedArrayExactlyAtLimit_ReturnsEveryIndex;
begin
  const Script = Format(TYPED_ARRAY_FORMAT, [SMALL_ARRAY_LENGTH]);

  AssertLengthWithinArrayLimit(Script + ' Object.keys(bytes).length');
end;

procedure TArrayResultLimitTests.JsonParseReviver_TypedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertTypedArrayKeysExceedArrayLimit(REVIVED_TYPED_ARRAY_SCRIPT);
end;

procedure TArrayResultLimitTests.ProxySet_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(PROXIED_ARRAY_SCRIPT + 'proxied[10] = 1;');
end;

procedure TArrayResultLimitTests.ProxySet_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit(PROXIED_ARRAY_SCRIPT + 'proxied[9] = 1; items.length');
end;

procedure TArrayResultLimitTests.ProxySet_ArrayLengthOverLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(PROXIED_ARRAY_SCRIPT + 'proxied.length = 11;');
end;

procedure TArrayResultLimitTests.ProxyDefineProperty_ArrayIndexAtLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(PROXIED_ARRAY_SCRIPT + 'Object.defineProperty(proxied, 10, { value: 1 });');
end;

procedure TArrayResultLimitTests.ProxyDefineProperty_LastArrayIndexWithinLimit_StoresTheElement;
begin
  AssertLengthWithinArrayLimit(PROXIED_ARRAY_SCRIPT + 'Object.defineProperty(proxied, 9, { value: 1 }); items.length');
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
  AssertExceedsArrayLimit(FAR_INDEX_ASSIGNMENT_SCRIPT);
end;

procedure TArrayResultLimitTests.DefineProperty_IndexFarBeyondLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit('Object.defineProperty([], 4000000000, { value: 1 });');
end;

procedure TArrayResultLimitTests.IndexAssignment_FarIndexWithoutArrayLimit_ExtendsTheLength;
begin
  FEngine.MaxArrayLength := NO_ARRAY_LIMIT;

  const Count: Double = EvaluateNumber(FAR_INDEX_ASSIGNMENT_SCRIPT + 'items.length');

  const ExpectedLength: Double = FAR_INDEX + 1;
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
  AssertExceedsArrayLimit(FULL_ARRAY_SCRIPT + 'items.push(10);');
end;

procedure TArrayResultLimitTests.Push_UpToTheLimit_AppendsEveryElement;
begin
  AssertLengthWithinArrayLimit(FULL_ARRAY_SCRIPT + 'items.length');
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
  FEngine.MaxArrayLength := SMALL_ARRAY_LENGTH;

  const Count: Double = EvaluateNumber(PARSED_ARRAY_OVER_LIMIT_SCRIPT + 'parsed.length');

  Assert.AreEqual(Double(ONE_OVER_SMALL_ARRAY_LENGTH), Count);
end;

procedure TArrayResultLimitTests.Push_OntoParsedArrayOverLimit_RaisesAllocationLimit;
begin
  AssertExceedsArrayLimit(PARSED_ARRAY_OVER_LIMIT_SCRIPT + 'parsed.push(12);');
end;

procedure TArrayResultLimitTests.Store_ExistingIndexOfParsedArrayOverLimit_StoresTheValue(const Statements: string);
begin
  FEngine.MaxArrayLength := SMALL_ARRAY_LENGTH;

  const Stored: Double = EvaluateNumber(PARSED_ARRAY_OVER_LIMIT_SCRIPT + Statements);

  Assert.AreEqual(Double(STORED_VALUE), Stored, Statements);
end;

procedure TArrayResultLimitTests.Store_PastTheEndOfParsedArrayOverLimit_RaisesAllocationLimit(const Statements: string);
begin
  AssertExceedsArrayLimit(PARSED_ARRAY_OVER_LIMIT_SCRIPT + Statements);
end;

end.
