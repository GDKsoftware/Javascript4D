unit JS4D.ProxyObjects;

{$SCOPEDENUMS ON}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  JS4D.PropertyKey,
  JS4D.PropertyNames,
  JS4D.ObjectHeap,
  JS4D.Types,
  JS4D.ObjectOperations,
  JS4D.ConstructorFunction;

type
  TJSTargetConstructor = reference to function(const Target: IJSFunction; const Args: TArray<TJSValue>;
                                               const NewTarget: IJSFunction): TJSValue;

  IJSProxyRuntime = interface
    ['{C41F7A02-5D3B-4B86-9E1C-72A8D0F6B3E5}']
    function GetObjectPrototype: IJSObject;
    function GetArrayPrototype: IJSObject;
    function Construct(const Target: IJSFunction; const Args: TArray<TJSValue>;
                       const NewTarget: IJSFunction): TJSValue;
    procedure ChargeStep;
    procedure EnsureKeyCount(const Count: Int64);
    function EnterOperation: IInterface;
    procedure LeaveOperation;
    procedure Detach;
    property ObjectPrototype: IJSObject read GetObjectPrototype;
    property ArrayPrototype: IJSObject read GetArrayPrototype;
  end;

  TJSOperationGuard = class(TInterfacedObject)
  private
    FRuntime: IJSProxyRuntime;

  public
    constructor Create(const Runtime: IJSProxyRuntime);
    destructor Destroy; override;
  end;

  TJSProxyRuntime = class(TJSHeapObject, IJSProxyRuntime)
  private
    const
      MAX_NESTED_OPERATIONS = 200;
      OPERATIONS_TOO_DEEP = 'Proxy operations are nested too deeply';
      ENGINE_FREED = 'A proxy cannot construct after its engine is freed';

    var
      FObjectPrototype: IJSObject;
      FArrayPrototype: IJSObject;
      FConstruct: TJSTargetConstructor;
      FChargeStep: TProc;
      FEnsureKeyCount: TProc<Int64>;
      FOperationDepth: Integer;

    function GetObjectPrototype: IJSObject;
    function GetArrayPrototype: IJSObject;

  protected
    procedure ReleaseReferences; override;
    procedure EnumerateHeapReferences(const Visit: TJSHeapVisitor); override;

  public
    constructor Create(const ObjectPrototype: IJSObject; const ArrayPrototype: IJSObject;
                       const Construct: TJSTargetConstructor; const ChargeStep: TProc;
                       const EnsureKeyCount: TProc<Int64>);
    destructor Destroy; override;

    function Construct(const Target: IJSFunction; const Args: TArray<TJSValue>;
                       const NewTarget: IJSFunction): TJSValue;
    procedure ChargeStep;
    procedure EnsureKeyCount(const Count: Int64);
    function EnterOperation: IInterface;
    procedure LeaveOperation;
    procedure Detach;
  end;

  TJSProxyTrap = record
    Operation: IInterface;
    Handler: IJSFunction;

    function IsAbsent: Boolean;
  end;

  TJSProxyCore = class(TInterfacedObject, IJSProxy)
  private
    const
      REVOKED = 'Cannot perform ''%s'' on a proxy that has been revoked';
      TRAP_NOT_CALLABLE = 'The ''%s'' trap of a proxy handler must be a function';
      TRAP_GET_PROTOTYPE_OF = METHOD_GET_PROTOTYPE_OF;
      TRAP_SET_PROTOTYPE_OF = METHOD_SET_PROTOTYPE_OF;
      TRAP_IS_EXTENSIBLE = METHOD_IS_EXTENSIBLE;
      TRAP_PREVENT_EXTENSIONS = METHOD_PREVENT_EXTENSIONS;
      TRAP_GET_OWN_PROPERTY_DESCRIPTOR = METHOD_GET_OWN_PROPERTY_DESCRIPTOR;
      TRAP_DEFINE_PROPERTY = METHOD_DEFINE_PROPERTY;
      TRAP_HAS = 'has';
      TRAP_GET = 'get';
      TRAP_SET = 'set';
      TRAP_DELETE_PROPERTY = METHOD_DELETE_PROPERTY;
      TRAP_OWN_KEYS = METHOD_OWN_KEYS;
      TRAP_APPLY = METHOD_APPLY;
      TRAP_CONSTRUCT = 'construct';
      PROTOTYPE_RESULT = '''getPrototypeOf'' on proxy: trap returned neither object nor null';
      PROTOTYPE_MISMATCH = '''getPrototypeOf'' on proxy: proxy target is non-extensible but the trap did not return ' +
                           'its actual prototype';
      SET_PROTOTYPE_MISMATCH = '''setPrototypeOf'' on proxy: trap returned truish for setting a new prototype on the ' +
                               'non-extensible proxy target';
      EXTENSIBLE_MISMATCH = '''isExtensible'' on proxy: trap result does not reflect extensibility of proxy target';
      PREVENT_EXTENSIONS_MISMATCH = '''preventExtensions'' on proxy: trap returned truish but the proxy target is ' +
                                    'extensible';
      DESCRIPTOR_RESULT = '''getOwnPropertyDescriptor'' on proxy: trap returned neither object nor undefined for ' +
                          'property ''%s''';
      DESCRIPTOR_HIDES_NON_CONFIGURABLE = '''getOwnPropertyDescriptor'' on proxy: trap returned undefined for ' +
                                          'property ''%s'' which is non-configurable in the proxy target';
      DESCRIPTOR_HIDES_FROM_NON_EXTENSIBLE = '''getOwnPropertyDescriptor'' on proxy: trap returned undefined for ' +
                                             'property ''%s'' which exists in the non-extensible proxy target';
      DESCRIPTOR_INCOMPATIBLE = '''getOwnPropertyDescriptor'' on proxy: trap returned descriptor for property ''%s'' ' +
                                'that is incompatible with the existing property in the proxy target';
      DESCRIPTOR_FALSE_NON_CONFIGURABLE = '''getOwnPropertyDescriptor'' on proxy: trap reported non-configurability ' +
                                          'for property ''%s'' which is either non-existent or configurable in the ' +
                                          'proxy target';
      DESCRIPTOR_FALSE_NON_WRITABLE = '''getOwnPropertyDescriptor'' on proxy: trap reported non-configurable and ' +
                                      'writable for property ''%s'' which is non-configurable, non-writable in the ' +
                                      'proxy target';
      DEFINE_NON_EXTENSIBLE = '''defineProperty'' on proxy: trap returned truish for adding property ''%s'' to the ' +
                              'non-extensible proxy target';
      DEFINE_NON_CONFIGURABLE_MISSING = '''defineProperty'' on proxy: trap returned truish for defining ' +
                                        'non-configurable property ''%s'' which is either non-existent or ' +
                                        'configurable in the proxy target';
      DEFINE_INCOMPATIBLE = '''defineProperty'' on proxy: trap returned truish for adding property ''%s'' that is ' +
                            'incompatible with the existing property in the proxy target';
      DEFINE_NON_WRITABLE = '''defineProperty'' on proxy: trap returned truish for defining non-configurable ' +
                            'property ' +
                            '''%s'' which cannot be non-writable, unless there exists a corresponding ' +
                            'non-configurable, non-writable property in the target';
      HAS_HIDES_NON_CONFIGURABLE = '''has'' on proxy: trap returned falsish for property ''%s'' which exists in the ' +
                                   'proxy target as non-configurable';
      HAS_HIDES_FROM_NON_EXTENSIBLE = '''has'' on proxy: trap returned falsish for property ''%s'' but the proxy ' +
                                      'target is not extensible';
      GET_VALUE_MISMATCH = '''get'' on proxy: property ''%s'' is a read-only and non-configurable data property on ' +
                           'the proxy target but the proxy did not return its actual value';
      GET_ACCESSOR_MISMATCH = '''get'' on proxy: property ''%s'' is a non-configurable accessor property on the ' +
                              'proxy target and does not have a getter function, but the trap did not return ' +
                              '''undefined''';
      SET_VALUE_MISMATCH = '''set'' on proxy: trap returned truish for property ''%s'' which exists in the proxy ' +
                           'target as a non-configurable and non-writable data property with a different value';
      SET_ACCESSOR_MISMATCH = '''set'' on proxy: trap returned truish for property ''%s'' which exists in the proxy ' +
                              'target as a non-configurable and non-writable accessor property without a setter';
      DELETE_NON_CONFIGURABLE = '''deleteProperty'' on proxy: trap returned truish for property ''%s'' which is ' +
                                'non-configurable in the proxy target';
      DELETE_NON_EXTENSIBLE = '''deleteProperty'' on proxy: trap returned truish for property ''%s'' but the proxy ' +
                              'target is non-extensible';
      KEYS_NOT_AN_OBJECT = '''ownKeys'' on proxy: trap returned a value that is not an object';
      KEYS_INVALID_ELEMENT = '''ownKeys'' on proxy: trap result must contain only strings and symbols';
      KEYS_DUPLICATE = '''ownKeys'' on proxy: trap returned duplicate entries';
      KEYS_MISSING_NON_CONFIGURABLE = '''ownKeys'' on proxy: trap result did not include ''%s''';
      KEYS_MISSING_FROM_NON_EXTENSIBLE = '''ownKeys'' on proxy: trap result did not include ''%s'' of the ' +
                                         'non-extensible proxy target';
      KEYS_EXTRA_FOR_NON_EXTENSIBLE = '''ownKeys'' on proxy: trap returned extra keys but proxy target is ' +
                                      'non-extensible';
      CONSTRUCT_RESULT = '''construct'' on proxy: trap returned non-object';
      NOT_CALLABLE = 'Proxy target is not a function';
      MAX_TARGET_NESTING = 256;
      NESTING_TOO_DEEP = 'Proxy targets are nested too deeply';

    var
      FRuntime: IJSProxyRuntime;
      FTarget: IJSObject;
      FTargetFunction: IJSFunction;
      FHandler: IJSObject;
      FSymbols: TDictionary<Integer, IJSSymbol>;

    procedure RequireSupportedNesting(const Target: IJSObject);
    function OpenTrap(const TrapName: string): TJSProxyTrap;
    function InvokeTrap(const Trap: TJSProxyTrap; const Args: TArray<TJSValue>): TJSValue;
    function DefinitionToObject(const Definition: TJSPropertyDefinition): TJSValue;
    class function CompleteDefinition(const Definition: TJSPropertyDefinition): TJSPropertyDescriptor; static;
    class function IsCompatible(const IsExtensible: Boolean; const Definition: TJSPropertyDefinition;
                                const HasCurrent: Boolean; const Current: TJSPropertyDescriptor): Boolean; static;
    class function IsCompatibleAccessor(const Definition: TJSPropertyDefinition;
                                        const Current: TJSPropertyDescriptor): Boolean; static;
    class function IsCompatibleData(const Definition: TJSPropertyDefinition;
                                    const Current: TJSPropertyDescriptor): Boolean; static;
    class procedure RaiseKeyError(const MessageFormat: string; const Name: TJSPropertyKey); static;
    procedure RequireMissingDescriptorAllowed(const Subject: IJSObject; const Name: TJSPropertyKey;
                                              const HasTargetDescriptor: Boolean;
                                              const TargetDescriptor: TJSPropertyDescriptor);
    procedure RequireDefineInvariants(const Subject: IJSObject; const Name: TJSPropertyKey;
                                      const Definition: TJSPropertyDefinition);
    function ListTargetKeys(const Subject: IJSObject): TArray<TJSPropertyKey>;
    procedure ClassifyTargetKeys(const Subject: IJSObject; const Configurable: TList<TJSPropertyKey>;
                                 const NonConfigurable: TList<TJSPropertyKey>);
    procedure ConsumeRequiredKeys(const Unchecked: THashSet<string>; const Required: TList<TJSPropertyKey>;
                                  const MissingFormat: string);
    function KeyFromValue(const Item: TJSValue): TJSPropertyKey;
    function ReadKeyList(const Source: TJSValue): TArray<TJSPropertyKey>;
    procedure CheckOwnKeys(const Keys: TArray<TJSPropertyKey>);
    procedure CheckOwnKeysAgainstTarget(const Subject: IJSObject; const Keys: TArray<TJSPropertyKey>);
    procedure RequireDescriptorMatches(const Subject: IJSObject; const Name: TJSPropertyKey;
                                       const Completed: TJSPropertyDescriptor;
                                       const Definition: TJSPropertyDefinition);

  public
    constructor Create(const Runtime: IJSProxyRuntime; const Target: IJSObject; const Handler: IJSObject);
    destructor Destroy; override;

    procedure Revoke;
    function IsRevoked: Boolean;
    procedure RequireLive(const Operation: string);
    function HoldsOnlyItsTargets: Boolean;
    procedure DetachTargets(const Pending: TList<IJSObject>);

    function HasProperty(const Name: TJSPropertyKey): Boolean;
    function GetPrototypeOf: IJSObject;
    function IsExtensible: Boolean;
    function DefineOwnProperty(const Name: TJSPropertyKey; const Definition: TJSPropertyDefinition): Boolean;
    function Call(const ThisTarget: IJSObject; const Args: TArray<TJSValue>): TJSValue;
    function Construct(const Args: TArray<TJSValue>; const NewTarget: IJSFunction): TJSValue;

    function GetWithReceiver(const Name: TJSPropertyKey; const Receiver: TJSValue): TJSValue;
    function SetWithReceiver(const Name: TJSPropertyKey; const Value: TJSValue; const Receiver: TJSValue): Boolean;
    function TryGetOwnProperty(const Name: TJSPropertyKey; out Descriptor: TJSPropertyDescriptor): Boolean;
    function DeleteOwnProperty(const Name: TJSPropertyKey): Boolean;
    function TryPreventExtensions: Boolean;
    function TrySetPrototype(const Prototype: IJSObject): Boolean;
    function OwnKeys: TArray<TJSPropertyKey>;
    function IsArrayProxy: Boolean;
    function GetProxyTarget: IJSObject;
    function GetProxyHandler: IJSObject;

    procedure AssignPrototype(const Prototype: IJSObject);
    function IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean;
    function OwnPropertyDescriptorOrDefault(const Name: TJSPropertyKey): TJSPropertyDescriptor;
    function HasOwnProperty(const Name: TJSPropertyKey): Boolean;
    procedure RequirePreventExtensions;
    procedure DefineFromDescriptor(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor);

    property Runtime: IJSProxyRuntime read FRuntime;
    property TargetFunction: IJSFunction read FTargetFunction;
  end;

  TJSProxyObject = class(TJSObjectImpl, IJSProxy, IJSIntegerIndexedKeys)
  private
    FProxyRef: IJSProxy;
    FCore: TJSProxyCore;

    function SelfValue: TJSValue;

  protected
    function GetPrototype: IJSObject; override;
    procedure SetPrototype(const Value: IJSObject); override;
    function LookupOwn(const Name: TJSPropertyKey; out Descriptor: TJSPropertyDescriptor): TJSOwnLookup; override;
    function StoresAllPropertiesInMap: Boolean; override;
    function HoldsNested: Boolean; override;
    procedure DetachNested(const Pending: TList<IJSObject>); override;
    procedure ReleaseReferences; override;
    procedure EnumerateHeapReferences(const Visit: TJSHeapVisitor); override;

  public
    constructor Create(const Core: TJSProxyCore);
    destructor Destroy; override;

    function HasProperty(const Name: TJSPropertyKey): Boolean; override;
    function GetProperty(const Name: TJSPropertyKey): TJSValue; override;
    procedure SetProperty(const Name: TJSPropertyKey; const Value: TJSValue); override;
    procedure DeleteProperty(const Name: TJSPropertyKey); override;
    function IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean; override;
    function GetOwnPropertyNames: TArray<string>; override;
    function GetOwnSymbolKeysInCreationOrder: TArray<TJSPropertyKey>; override;
    function IsFrozen: Boolean; override;
    function IsSealed: Boolean; override;
    function IsExtensible: Boolean; override;
    procedure Freeze; override;
    procedure Seal; override;
    procedure PreventExtensions; override;
    function GetOwnPropertyDescriptor(const Name: TJSPropertyKey): TJSPropertyDescriptor; override;
    function HasOwnProperty(const Name: TJSPropertyKey): Boolean; override;
    procedure DefineProperty(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor); override;
    function DefineOwnProperty(const Name: TJSPropertyKey; const Definition: TJSPropertyDefinition): Boolean; override;
    function TryGetPropertyDescriptor(const Name: TJSPropertyKey;
                                      out Descriptor: TJSPropertyDescriptor): Boolean; override;
    function IsInvalidIndexKey(const Name: TJSPropertyKey): Boolean;

    property ProxyImplementation: IJSProxy read FProxyRef implements IJSProxy;
  end;

  TJSProxyFunction = class(TJSFunctionImpl, IJSProxy, IJSNativeConstructor, IJSIntegerIndexedKeys)
  private
    FProxyRef: IJSProxy;
    FCore: TJSProxyCore;

    function SelfValue: TJSValue;

  protected
    function GetPrototype: IJSObject; override;
    procedure SetPrototype(const Value: IJSObject); override;
    function LookupOwn(const Name: TJSPropertyKey; out Descriptor: TJSPropertyDescriptor): TJSOwnLookup; override;
    function StoresAllPropertiesInMap: Boolean; override;
    function HoldsNested: Boolean; override;
    procedure DetachNested(const Pending: TList<IJSObject>); override;
    procedure ReleaseReferences; override;

  public
    constructor Create(const Core: TJSProxyCore; const IsConstructorTarget: Boolean);
    destructor Destroy; override;

    function HasProperty(const Name: TJSPropertyKey): Boolean; override;
    function GetProperty(const Name: TJSPropertyKey): TJSValue; override;
    procedure SetProperty(const Name: TJSPropertyKey; const Value: TJSValue); override;
    procedure DeleteProperty(const Name: TJSPropertyKey); override;
    function IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean; override;
    function GetOwnPropertyNames: TArray<string>; override;
    function GetOwnSymbolKeysInCreationOrder: TArray<TJSPropertyKey>; override;
    function IsFrozen: Boolean; override;
    function IsSealed: Boolean; override;
    function IsExtensible: Boolean; override;
    procedure Freeze; override;
    procedure Seal; override;
    procedure PreventExtensions; override;
    function GetOwnPropertyDescriptor(const Name: TJSPropertyKey): TJSPropertyDescriptor; override;
    function HasOwnProperty(const Name: TJSPropertyKey): Boolean; override;
    procedure DefineProperty(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor); override;
    function DefineOwnProperty(const Name: TJSPropertyKey; const Definition: TJSPropertyDefinition): Boolean; override;
    function TryGetPropertyDescriptor(const Name: TJSPropertyKey;
                                      out Descriptor: TJSPropertyDescriptor): Boolean; override;
    function IsInvalidIndexKey(const Name: TJSPropertyKey): Boolean;

    function ConstructWith(const Args: TArray<TJSValue>; const NewTarget: IJSFunction): TJSValue;

    property ProxyImplementation: IJSProxy read FProxyRef implements IJSProxy;
  end;

  TJSProxyFactory = class
  public
    class function CreateProxy(const Runtime: IJSProxyRuntime; const Target: IJSObject;
                               const Handler: IJSObject): IJSObject; static;
  end;

implementation

uses
  JS4D.Errors,
  JS4D.ArrayLike,
  JS4D.SymbolRegistry,
  JS4D.PropertyDescriptors,
  JS4D.BinaryData;

type
  TJSIntegrityLevel = (Sealed, Frozen);

  TJSProxyShared = class
  public
    class function ObjectOrNull(const Value: IJSObject): TJSValue; static;
    class function ObjectOrUndefined(const Value: IJSObject): TJSValue; static;
    class function InheritedAccessor(const Proxy: IJSProxy; const Name: TJSPropertyKey): TJSPropertyDescriptor; static;
    class function StringKeys(const Keys: TArray<TJSPropertyKey>): TArray<string>; static;
    class function SymbolKeys(const Keys: TArray<TJSPropertyKey>): TArray<TJSPropertyKey>; static;
    class function TestIntegrity(const Core: TJSProxyCore; const Level: TJSIntegrityLevel): Boolean; static;
    class procedure SetIntegrity(const Core: TJSProxyCore; const Level: TJSIntegrityLevel); static;
    class procedure DefineOrRaise(const Core: TJSProxyCore; const Name: TJSPropertyKey;
                                  const Definition: TJSPropertyDefinition); static;
    class function ToDefinition(const Descriptor: TJSPropertyDescriptor): TJSPropertyDefinition; static;
    class function HoldsOnlyItsTargets(const Core: TJSProxyCore): Boolean; static;
    class procedure DetachTargets(const Core: TJSProxyCore; const Pending: TList<IJSObject>); static;
    class procedure Revoke(const Core: TJSProxyCore); static;
  end;

const
  PREVENT_FAILED = 'Cannot prevent extensions on this proxy';
  SET_PROTOTYPE_FAILED = 'Cannot set the prototype of this proxy';
  INHERITED_ACCESSOR = 'proxy';
  EMPTY_FUNCTION_NAME = '';
  ATTRIBUTE_VALUE = 'value';
  ATTRIBUTE_WRITABLE = 'writable';
  ATTRIBUTE_GET = 'get';
  ATTRIBUTE_SET = 'set';
  ATTRIBUTE_ENUMERABLE = 'enumerable';
  ATTRIBUTE_CONFIGURABLE = 'configurable';

{ TJSProxyRuntime }

constructor TJSProxyRuntime.Create(const ObjectPrototype: IJSObject; const ArrayPrototype: IJSObject;
                                   const Construct: TJSTargetConstructor; const ChargeStep: TProc;
                                   const EnsureKeyCount: TProc<Int64>);
begin
  inherited Create;

  FEnsureKeyCount := EnsureKeyCount;
  FObjectPrototype := ObjectPrototype;
  FArrayPrototype := ArrayPrototype;
  FConstruct := Construct;
  FChargeStep := ChargeStep;
end;

destructor TJSProxyRuntime.Destroy;
begin
  Detach;
  ReleaseReferences;
  inherited;
end;

procedure TJSProxyRuntime.ReleaseReferences;
begin
  FObjectPrototype := nil;
  FArrayPrototype := nil;
end;

procedure TJSProxyRuntime.EnumerateHeapReferences(const Visit: TJSHeapVisitor);
begin
  ReportReference(Visit, FObjectPrototype);
  ReportReference(Visit, FArrayPrototype);
end;

function TJSProxyRuntime.GetObjectPrototype: IJSObject;
begin
  Result := FObjectPrototype;
end;

function TJSProxyRuntime.GetArrayPrototype: IJSObject;
begin
  Result := FArrayPrototype;
end;

function TJSProxyRuntime.Construct(const Target: IJSFunction; const Args: TArray<TJSValue>;
                                   const NewTarget: IJSFunction): TJSValue;
begin
  if not Assigned(FConstruct) then
    raise TJSErrorFactory.TypeError(ENGINE_FREED);

  Result := FConstruct(Target, Args, NewTarget);
end;

procedure TJSProxyRuntime.ChargeStep;
begin
  if Assigned(FChargeStep) then
    FChargeStep();
end;

procedure TJSProxyRuntime.EnsureKeyCount(const Count: Int64);
begin
  if Assigned(FEnsureKeyCount) then
    FEnsureKeyCount(Count);
end;

procedure TJSProxyRuntime.Detach;
begin
  FEnsureKeyCount := nil;
  FChargeStep := nil;
  FConstruct := nil;
end;

function TJSProxyRuntime.EnterOperation: IInterface;
begin
  const ExceedsDepth = (FOperationDepth >= MAX_NESTED_OPERATIONS);
  if ExceedsDepth then
    raise TJSErrorFactory.RangeError(OPERATIONS_TOO_DEEP);

  Inc(FOperationDepth);
  Result := TJSOperationGuard.Create(Self);
end;

procedure TJSProxyRuntime.LeaveOperation;
begin
  Dec(FOperationDepth);
end;

{ TJSProxyTrap }

function TJSProxyTrap.IsAbsent: Boolean;
begin
  Result := not Assigned(Handler);
end;

{ TJSOperationGuard }

constructor TJSOperationGuard.Create(const Runtime: IJSProxyRuntime);
begin
  inherited Create;
  FRuntime := Runtime;
end;

destructor TJSOperationGuard.Destroy;
begin
  FRuntime.LeaveOperation;
  inherited;
end;

{ TJSProxyCore }

constructor TJSProxyCore.Create(const Runtime: IJSProxyRuntime; const Target: IJSObject; const Handler: IJSObject);
begin
  inherited Create;

  RequireSupportedNesting(Target);

  FRuntime := Runtime;
  FTarget := Target;
  FHandler := Handler;
  Supports(Target, IJSFunction, FTargetFunction);
end;

procedure TJSProxyCore.RequireSupportedNesting(const Target: IJSObject);
begin
  var Nesting := 0;
  var Current := Target;
  var Nested: IJSProxy;
  while Supports(Current, IJSProxy, Nested) do
  begin
    Inc(Nesting);
    const ExceedsNesting = (Nesting >= MAX_TARGET_NESTING);
    if ExceedsNesting then
      raise TJSErrorFactory.RangeError(NESTING_TOO_DEEP);

    Current := Nested.GetProxyTarget;
  end;
end;

destructor TJSProxyCore.Destroy;
begin
  FSymbols.Free;
  inherited;
end;

function TJSProxyCore.HoldsOnlyItsTargets: Boolean;
begin
  Result := (RefCount = 1) and (Assigned(FTarget) or Assigned(FHandler));
end;

procedure TJSProxyCore.DetachTargets(const Pending: TList<IJSObject>);
begin
  if Assigned(FTarget) then
    Pending.Add(FTarget);

  if Assigned(FHandler) then
    Pending.Add(FHandler);

  FTarget := nil;
  FTargetFunction := nil;
  FHandler := nil;
end;

procedure TJSProxyCore.Revoke;
begin
  FTarget := nil;
  FTargetFunction := nil;
  FHandler := nil;
end;

function TJSProxyCore.IsRevoked: Boolean;
begin
  Result := not Assigned(FHandler);
end;

procedure TJSProxyCore.RequireLive(const Operation: string);
begin
  if IsRevoked then
  begin
    const Message = Format(REVOKED, [Operation]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.OpenTrap(const TrapName: string): TJSProxyTrap;
begin
  Result.Operation := FRuntime.EnterOperation;
  Result.Handler := nil;

  RequireLive(TrapName);
  FRuntime.ChargeStep;

  const TrapValue = FHandler.GetProperty(TrapName);
  if TrapValue.IsNullOrUndefined then
    Exit;

  if not TrapValue.TryGetFunction(Result.Handler) then
  begin
    const Message = Format(TRAP_NOT_CALLABLE, [TrapName]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.InvokeTrap(const Trap: TJSProxyTrap; const Args: TArray<TJSValue>): TJSValue;
begin
  Result := Trap.Handler.Call(FHandler, Args);
end;

function TJSProxyCore.DefinitionToObject(const Definition: TJSPropertyDefinition): TJSValue;
begin
  const Described: IJSObject = TJSObject.Create;
  Described.Prototype := FRuntime.ObjectPrototype;

  if Definition.HasValue then
    Described.SetProperty(ATTRIBUTE_VALUE, Definition.Value);

  if Definition.HasWritable then
  begin
    const AttributeValue = TJSValue.CreateBoolean(Definition.Writable);
    Described.SetProperty(ATTRIBUTE_WRITABLE, AttributeValue);
  end;

  if Definition.HasGetter then
    Described.SetProperty(ATTRIBUTE_GET, Definition.Getter);

  if Definition.HasSetter then
    Described.SetProperty(ATTRIBUTE_SET, Definition.Setter);

  if Definition.HasEnumerable then
  begin
    const AttributeValue = TJSValue.CreateBoolean(Definition.Enumerable);
    Described.SetProperty(ATTRIBUTE_ENUMERABLE, AttributeValue);
  end;

  if Definition.HasConfigurable then
  begin
    const AttributeValue = TJSValue.CreateBoolean(Definition.Configurable);
    Described.SetProperty(ATTRIBUTE_CONFIGURABLE, AttributeValue);
  end;

  Result := TJSValue.CreateObject(Described);
end;

class function TJSProxyCore.CompleteDefinition(const Definition: TJSPropertyDefinition): TJSPropertyDescriptor;
begin
  Result := Default(TJSPropertyDescriptor);
  Result.Value := TJSValue.CreateUndefined;
  Result.Enumerable := Definition.HasEnumerable and Definition.Enumerable;
  Result.Configurable := Definition.HasConfigurable and Definition.Configurable;

  if Definition.IsAccessorDefinition then
  begin
    Result.IsAccessor := True;
    Result.Getter := TJSValue.CreateUndefined;
    Result.Setter := TJSValue.CreateUndefined;

    if Definition.HasGetter then
      Result.Getter := Definition.Getter;

    if Definition.HasSetter then
      Result.Setter := Definition.Setter;

    Exit;
  end;

  if Definition.HasValue then
    Result.Value := Definition.Value;

  Result.Writable := Definition.HasWritable and Definition.Writable;
end;

class function TJSProxyCore.IsCompatibleAccessor(const Definition: TJSPropertyDefinition;
                                                 const Current: TJSPropertyDescriptor): Boolean;
begin
  const ChangesGetter = (Definition.HasGetter and (not Definition.Getter.SameValue(Current.Getter)));
  const ChangesSetter = (Definition.HasSetter and (not Definition.Setter.SameValue(Current.Setter)));

  Result := not (ChangesGetter or ChangesSetter);
end;

class function TJSProxyCore.IsCompatibleData(const Definition: TJSPropertyDefinition;
                                             const Current: TJSPropertyDescriptor): Boolean;
begin
  if Current.Writable then
    Exit(True);

  const BecomesWritable = (Definition.HasWritable and Definition.Writable);
  const ChangesValue = (Definition.HasValue and (not Definition.Value.SameValue(Current.Value)));

  Result := not (BecomesWritable or ChangesValue);
end;

class function TJSProxyCore.IsCompatible(const IsExtensible: Boolean; const Definition: TJSPropertyDefinition;
                                         const HasCurrent: Boolean;
                                         const Current: TJSPropertyDescriptor): Boolean;
begin
  if not HasCurrent then
    Exit(IsExtensible);

  if Definition.IsEmpty or Current.Configurable then
    Exit(True);

  const BecomesConfigurable = Definition.HasConfigurable and Definition.Configurable;
  const ChangesEnumerable = Definition.HasEnumerable and (Definition.Enumerable <> Current.Enumerable);
  if BecomesConfigurable or ChangesEnumerable then
    Exit(False);

  const ChangesKind = (Definition.IsAccessorDefinition and (not Current.IsAccessor)) or
                      (Definition.IsDataDefinition and Current.IsAccessor);
  if ChangesKind then
    Exit(False);

  if Current.IsAccessor then
    Result := IsCompatibleAccessor(Definition, Current)
  else
    Result := IsCompatibleData(Definition, Current);
end;

class procedure TJSProxyCore.RaiseKeyError(const MessageFormat: string; const Name: TJSPropertyKey);
begin
  const Message = Format(MessageFormat, [Name.Text]);

  raise TJSErrorFactory.TypeError(Message);
end;

function TJSProxyCore.HasProperty(const Name: TJSPropertyKey): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_HAS);
  if Trap.IsAbsent then
  begin
    Result := Subject.HasProperty(Name);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const NameValue = TJSObjectOperations.KeyToValue(Name);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, NameValue]);
  Result := TrapResult.ToBoolean;
  if Result then
    Exit;

  var TargetDescriptor: TJSPropertyDescriptor;
  if not TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor) then
    Exit;

  if not TargetDescriptor.Configurable then
  begin
    const Message = Format(HAS_HIDES_NON_CONFIGURABLE, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;

  if not Subject.IsExtensible then
  begin
    const Message = Format(HAS_HIDES_FROM_NON_EXTENSIBLE, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.GetPrototypeOf: IJSObject;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_GET_PROTOTYPE_OF);
  if Trap.IsAbsent then
    Exit(Subject.Prototype);

  const SubjectValue = TJSValue.CreateObject(Subject);
  const Proposed = InvokeTrap(Trap, [SubjectValue]);
  const IsValid = Proposed.IsObject or Proposed.IsNull;
  if not IsValid then
    raise TJSErrorFactory.TypeError(PROTOTYPE_RESULT);

  Result := Proposed.ToObject;
  if Subject.IsExtensible then
    Exit;

  const IsActualPrototype = TJSObjectOperations.IsSameObject(Result, Subject.Prototype);
  if not IsActualPrototype then
    raise TJSErrorFactory.TypeError(PROTOTYPE_MISMATCH);
end;

function TJSProxyCore.TrySetPrototype(const Prototype: IJSObject): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_SET_PROTOTYPE_OF);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.SetPrototypeOf(Subject, Prototype);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const PrototypeValue = TJSProxyShared.ObjectOrNull(Prototype);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, PrototypeValue]);
  Result := TrapResult.ToBoolean;
  if (not Result) or Subject.IsExtensible then
    Exit;

  const IsActualPrototype = TJSObjectOperations.IsSameObject(Prototype, Subject.Prototype);
  if not IsActualPrototype then
    raise TJSErrorFactory.TypeError(SET_PROTOTYPE_MISMATCH);
end;

function TJSProxyCore.IsExtensible: Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_IS_EXTENSIBLE);
  if Trap.IsAbsent then
    Exit(Subject.IsExtensible);

  const SubjectValue = TJSValue.CreateObject(Subject);
  const TrapResult = InvokeTrap(Trap, [SubjectValue]);
  Result := TrapResult.ToBoolean;

  const IsMismatch = (Result <> Subject.IsExtensible);
  if IsMismatch then
    raise TJSErrorFactory.TypeError(EXTENSIBLE_MISMATCH);
end;

function TJSProxyCore.TryPreventExtensions: Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_PREVENT_EXTENSIONS);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.PreventExtensions(Subject);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const TrapResult = InvokeTrap(Trap, [SubjectValue]);
  Result := TrapResult.ToBoolean;
  if Result and Subject.IsExtensible then
    raise TJSErrorFactory.TypeError(PREVENT_EXTENSIONS_MISMATCH);
end;

procedure TJSProxyCore.RequireDescriptorMatches(const Subject: IJSObject; const Name: TJSPropertyKey;
                                                const Completed: TJSPropertyDescriptor;
                                                const Definition: TJSPropertyDefinition);
begin
  var TargetDescriptor: TJSPropertyDescriptor;
  const HasTargetDescriptor = TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor);

  const CompletedDefinition = TJSProxyShared.ToDefinition(Completed);
  const IsCompatibleResult = IsCompatible(Subject.IsExtensible, CompletedDefinition, HasTargetDescriptor,
                                          TargetDescriptor);
  if not IsCompatibleResult then
    RaiseKeyError(DESCRIPTOR_INCOMPATIBLE, Name);

  if Completed.Configurable then
    Exit;

  const IsConfigurableInTarget = (not HasTargetDescriptor) or TargetDescriptor.Configurable;
  if IsConfigurableInTarget then
    RaiseKeyError(DESCRIPTOR_FALSE_NON_CONFIGURABLE, Name);

  const ReportsNonWritable = Definition.HasWritable and (not Definition.Writable);
  const IsWritableInTarget = (not TargetDescriptor.IsAccessor) and TargetDescriptor.Writable;
  if ReportsNonWritable and IsWritableInTarget then
    RaiseKeyError(DESCRIPTOR_FALSE_NON_WRITABLE, Name);
end;

procedure TJSProxyCore.RequireMissingDescriptorAllowed(const Subject: IJSObject; const Name: TJSPropertyKey;
                                                       const HasTargetDescriptor: Boolean;
                                                       const TargetDescriptor: TJSPropertyDescriptor);
begin
  if not HasTargetDescriptor then
    Exit;

  if not TargetDescriptor.Configurable then
    RaiseKeyError(DESCRIPTOR_HIDES_NON_CONFIGURABLE, Name);

  if not Subject.IsExtensible then
    RaiseKeyError(DESCRIPTOR_HIDES_FROM_NON_EXTENSIBLE, Name);
end;

function TJSProxyCore.TryGetOwnProperty(const Name: TJSPropertyKey; out Descriptor: TJSPropertyDescriptor): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_GET_OWN_PROPERTY_DESCRIPTOR);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.TryGetOwnProperty(Subject, Name, Descriptor);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const KeyValue = TJSObjectOperations.KeyToValue(Name);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, KeyValue]);
  const IsValid = TrapResult.IsObject or TrapResult.IsUndefined;
  if not IsValid then
    RaiseKeyError(DESCRIPTOR_RESULT, Name);

  var TargetDescriptor: TJSPropertyDescriptor;
  const HasTargetDescriptor = TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor);

  if TrapResult.IsUndefined then
  begin
    RequireMissingDescriptorAllowed(Subject, Name, HasTargetDescriptor, TargetDescriptor);
    Result := False;
    Exit;
  end;

  const Definition = TJSPropertyDescriptors.ToDefinition(TrapResult);
  Descriptor := CompleteDefinition(Definition);
  RequireDescriptorMatches(Subject, Name, Descriptor, Definition);
  Result := True;
end;

procedure TJSProxyCore.RequireDefineInvariants(const Subject: IJSObject; const Name: TJSPropertyKey;
                                               const Definition: TJSPropertyDefinition);
begin
  var TargetDescriptor: TJSPropertyDescriptor;
  const HasTargetDescriptor = TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor);
  const SettingNonConfigurable = Definition.HasConfigurable and (not Definition.Configurable);

  if not HasTargetDescriptor then
  begin
    if not Subject.IsExtensible then
      RaiseKeyError(DEFINE_NON_EXTENSIBLE, Name);

    if SettingNonConfigurable then
      RaiseKeyError(DEFINE_NON_CONFIGURABLE_MISSING, Name);

    Exit;
  end;

  if not IsCompatible(Subject.IsExtensible, Definition, True, TargetDescriptor) then
    RaiseKeyError(DEFINE_INCOMPATIBLE, Name);

  if SettingNonConfigurable and TargetDescriptor.Configurable then
    RaiseKeyError(DEFINE_NON_CONFIGURABLE_MISSING, Name);

  const IsNonConfigurableWritableData = (not TargetDescriptor.IsAccessor) and (not TargetDescriptor.Configurable) and
                                        TargetDescriptor.Writable;
  const SettingNonWritable = Definition.HasWritable and (not Definition.Writable);
  if IsNonConfigurableWritableData and SettingNonWritable then
    RaiseKeyError(DEFINE_NON_WRITABLE, Name);
end;

function TJSProxyCore.DefineOwnProperty(const Name: TJSPropertyKey; const Definition: TJSPropertyDefinition): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_DEFINE_PROPERTY);
  if Trap.IsAbsent then
  begin
    Result := Subject.DefineOwnProperty(Name, Definition);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const KeyValue = TJSObjectOperations.KeyToValue(Name);
  const Described = DefinitionToObject(Definition);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, KeyValue, Described]);
  Result := TrapResult.ToBoolean;
  if Result then
    RequireDefineInvariants(Subject, Name, Definition);
end;

function TJSProxyCore.GetWithReceiver(const Name: TJSPropertyKey; const Receiver: TJSValue): TJSValue;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_GET);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.GetWithReceiver(Subject, Name, Receiver);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const NameValue = TJSObjectOperations.KeyToValue(Name);
  Result := InvokeTrap(Trap, [SubjectValue, NameValue, Receiver]);

  var TargetDescriptor: TJSPropertyDescriptor;
  const IsLocked = TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor) and
                   (not TargetDescriptor.Configurable);
  if not IsLocked then
    Exit;

  const HidesValue = (not TargetDescriptor.IsAccessor) and (not TargetDescriptor.Writable) and
                     (not Result.SameValue(TargetDescriptor.Value));
  if HidesValue then
  begin
    const Message = Format(GET_VALUE_MISMATCH, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;

  const HidesMissingGetter = TargetDescriptor.IsAccessor and TargetDescriptor.Getter.IsUndefined and
                             (not Result.IsUndefined);
  if HidesMissingGetter then
  begin
    const Message = Format(GET_ACCESSOR_MISMATCH, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.SetWithReceiver(const Name: TJSPropertyKey; const Value: TJSValue;
                                      const Receiver: TJSValue): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_SET);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.SetWithReceiver(Subject, Name, Value, Receiver);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const NameValue = TJSObjectOperations.KeyToValue(Name);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, NameValue, Value, Receiver]);
  Result := TrapResult.ToBoolean;
  if not Result then
    Exit;

  var TargetDescriptor: TJSPropertyDescriptor;
  const IsLocked = TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor) and
                   (not TargetDescriptor.Configurable);
  if not IsLocked then
    Exit;

  const ChangesValue = (not TargetDescriptor.IsAccessor) and (not TargetDescriptor.Writable) and
                       (not Value.SameValue(TargetDescriptor.Value));
  if ChangesValue then
  begin
    const Message = Format(SET_VALUE_MISMATCH, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;

  const LacksSetter = TargetDescriptor.IsAccessor and TargetDescriptor.Setter.IsUndefined;
  if LacksSetter then
  begin
    const Message = Format(SET_ACCESSOR_MISMATCH, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.DeleteOwnProperty(const Name: TJSPropertyKey): Boolean;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_DELETE_PROPERTY);
  if Trap.IsAbsent then
  begin
    Result := TJSObjectOperations.DeleteOwnProperty(Subject, Name);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const NameValue = TJSObjectOperations.KeyToValue(Name);
  const TrapResult = InvokeTrap(Trap, [SubjectValue, NameValue]);
  Result := TrapResult.ToBoolean;
  if not Result then
    Exit;

  var TargetDescriptor: TJSPropertyDescriptor;
  if not TJSObjectOperations.TryGetOwnProperty(Subject, Name, TargetDescriptor) then
    Exit;

  if not TargetDescriptor.Configurable then
  begin
    const Message = Format(DELETE_NON_CONFIGURABLE, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;

  if not Subject.IsExtensible then
  begin
    const Message = Format(DELETE_NON_EXTENSIBLE, [Name.Text]);
    raise TJSErrorFactory.TypeError(Message);
  end;
end;

function TJSProxyCore.KeyFromValue(const Item: TJSValue): TJSPropertyKey;
begin
  if Item.IsString then
    Exit(Item.AsString);

  if not Item.IsSymbol then
    raise TJSErrorFactory.TypeError(KEYS_INVALID_ELEMENT);

  if not Assigned(FSymbols) then
    FSymbols := TDictionary<Integer, IJSSymbol>.Create;

  Result := Item.AsSymbolKey;

  var Symbol: IJSSymbol;
  if Supports(Item.AsObject, IJSSymbol, Symbol) then
    FSymbols.AddOrSetValue(Result.SymbolId, Symbol);
end;

function TJSProxyCore.ReadKeyList(const Source: TJSValue): TArray<TJSPropertyKey>;
begin
  if not Source.IsObject then
    raise TJSErrorFactory.TypeError(KEYS_NOT_AN_OBJECT);

  const List = Source.ToObject;
  const Count = TJSArrayLike.ToLength(List);
  FRuntime.EnsureKeyCount(Count);
  SetLength(Result, Count);

  for var Position := 0 to Count - 1 do
  begin
    const ItemName = TJSArrayLike.IndexName(Position);
    const Item = List.GetProperty(ItemName);
    Result[Position] := KeyFromValue(Item);
  end;
end;

procedure TJSProxyCore.CheckOwnKeys(const Keys: TArray<TJSPropertyKey>);
begin
  const Seen = THashSet<string>.Create;
  try
    for var Key in Keys do
    begin
      const IsNew = Seen.Add(Key.Stored);
      if not IsNew then
        raise TJSErrorFactory.TypeError(KEYS_DUPLICATE);
    end;
  finally
    Seen.Free;
  end;
end;

function TJSProxyCore.ListTargetKeys(const Subject: IJSObject): TArray<TJSPropertyKey>;
begin
  var TypedArray: IJSTypedArray;
  if Supports(Subject, IJSTypedArray, TypedArray) then
    FRuntime.EnsureKeyCount(TypedArray.Length);

  Result := TJSObjectOperations.OwnKeys(Subject);
end;

procedure TJSProxyCore.ClassifyTargetKeys(const Subject: IJSObject; const Configurable: TList<TJSPropertyKey>;
                                          const NonConfigurable: TList<TJSPropertyKey>);
begin
  const TargetKeys = ListTargetKeys(Subject);

  for var Key in TargetKeys do
  begin
    var Descriptor: TJSPropertyDescriptor;
    const IsLocked = TJSObjectOperations.TryGetOwnProperty(Subject, Key, Descriptor) and
                     (not Descriptor.Configurable);
    if IsLocked then
      NonConfigurable.Add(Key)
    else
      Configurable.Add(Key);
  end;
end;

procedure TJSProxyCore.ConsumeRequiredKeys(const Unchecked: THashSet<string>; const Required: TList<TJSPropertyKey>;
                                           const MissingFormat: string);
begin
  for var Key in Required do
  begin
    if not Unchecked.Contains(Key.Stored) then
      RaiseKeyError(MissingFormat, Key);

    Unchecked.Remove(Key.Stored);
  end;
end;

procedure TJSProxyCore.CheckOwnKeysAgainstTarget(const Subject: IJSObject; const Keys: TArray<TJSPropertyKey>);
begin
  const IsTargetExtensible = Subject.IsExtensible;

  const Unchecked = THashSet<string>.Create;
  const Configurable = TList<TJSPropertyKey>.Create;
  const NonConfigurable = TList<TJSPropertyKey>.Create;
  try
    ClassifyTargetKeys(Subject, Configurable, NonConfigurable);

    for var Key in Keys do
    begin
      Unchecked.Add(Key.Stored);
    end;

    const NeedsNoCheck = (IsTargetExtensible and (NonConfigurable.Count = 0));
    if NeedsNoCheck then
      Exit;

    ConsumeRequiredKeys(Unchecked, NonConfigurable, KEYS_MISSING_NON_CONFIGURABLE);
    if IsTargetExtensible then
      Exit;

    ConsumeRequiredKeys(Unchecked, Configurable, KEYS_MISSING_FROM_NON_EXTENSIBLE);

    const HasExtraKeys = (Unchecked.Count > 0);
    if HasExtraKeys then
      raise TJSErrorFactory.TypeError(KEYS_EXTRA_FOR_NON_EXTENSIBLE);
  finally
    NonConfigurable.Free;
    Configurable.Free;
    Unchecked.Free;
  end;
end;

function TJSProxyCore.OwnKeys: TArray<TJSPropertyKey>;
begin
  const Subject = FTarget;

  const Trap = OpenTrap(TRAP_OWN_KEYS);
  if Trap.IsAbsent then
  begin
    Result := ListTargetKeys(Subject);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const TrapResult = InvokeTrap(Trap, [SubjectValue]);
  Result := ReadKeyList(TrapResult);
  CheckOwnKeys(Result);
  CheckOwnKeysAgainstTarget(Subject, Result);
end;

function TJSProxyCore.GetProxyTarget: IJSObject;
begin
  Result := FTarget;
end;

function TJSProxyCore.GetProxyHandler: IJSObject;
begin
  Result := FHandler;
end;

procedure TJSProxyCore.AssignPrototype(const Prototype: IJSObject);
begin
  if not TrySetPrototype(Prototype) then
    raise TJSErrorFactory.TypeError(SET_PROTOTYPE_FAILED);
end;

function TJSProxyCore.IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean;
begin
  var Descriptor: TJSPropertyDescriptor;
  const IsFound = TryGetOwnProperty(Name, Descriptor);

  Result := ((not IsFound) or Descriptor.Configurable);
end;

function TJSProxyCore.OwnPropertyDescriptorOrDefault(const Name: TJSPropertyKey): TJSPropertyDescriptor;
begin
  if TryGetOwnProperty(Name, Result) then
    Exit;

  Result := Default(TJSPropertyDescriptor);
  Result.Value := TJSValue.CreateUndefined;
end;

function TJSProxyCore.HasOwnProperty(const Name: TJSPropertyKey): Boolean;
begin
  var Descriptor: TJSPropertyDescriptor;

  Result := TryGetOwnProperty(Name, Descriptor);
end;

procedure TJSProxyCore.RequirePreventExtensions;
begin
  if not TryPreventExtensions then
    raise TJSErrorFactory.TypeError(PREVENT_FAILED);
end;

procedure TJSProxyCore.DefineFromDescriptor(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor);
begin
  const Definition = TJSProxyShared.ToDefinition(Descriptor);

  DefineOwnProperty(Name, Definition);
end;

function TJSProxyCore.IsArrayProxy: Boolean;
begin
  const Subject = FTarget;

  RequireLive('IsArray');

  const SubjectValue = TJSValue.CreateObject(Subject);

  Result := TJSObjectOperations.IsArray(SubjectValue);
end;

function TJSProxyCore.Call(const ThisTarget: IJSObject; const Args: TArray<TJSValue>): TJSValue;
begin
  const Subject = FTarget;
  const SubjectFunction = FTargetFunction;

  const Trap = OpenTrap(TRAP_APPLY);
  if not Assigned(SubjectFunction) then
    raise TJSErrorFactory.TypeError(NOT_CALLABLE);

  if Trap.IsAbsent then
  begin
    Result := SubjectFunction.Call(ThisTarget, Args);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const ThisValue = TJSProxyShared.ObjectOrUndefined(ThisTarget);
  const ArgumentsArray = TJSArrayLike.CreateArray(FRuntime.ArrayPrototype, Args);

  Result := InvokeTrap(Trap, [SubjectValue, ThisValue, ArgumentsArray]);
end;

function TJSProxyCore.Construct(const Args: TArray<TJSValue>; const NewTarget: IJSFunction): TJSValue;
begin
  const Subject = FTarget;
  const SubjectFunction = FTargetFunction;

  const Trap = OpenTrap(TRAP_CONSTRUCT);
  if not Assigned(SubjectFunction) then
    raise TJSErrorFactory.TypeError(NOT_CALLABLE);

  if Trap.IsAbsent then
  begin
    Result := FRuntime.Construct(SubjectFunction, Args, NewTarget);
    Exit;
  end;

  const SubjectValue = TJSValue.CreateObject(Subject);
  const ArgumentsArray = TJSArrayLike.CreateArray(FRuntime.ArrayPrototype, Args);
  const NewTargetValue = TJSValue.CreateObject(NewTarget);

  Result := InvokeTrap(Trap, [SubjectValue, ArgumentsArray, NewTargetValue]);
  if not Result.IsObject then
    raise TJSErrorFactory.TypeError(CONSTRUCT_RESULT);
end;

{ TJSProxyShared }

class function TJSProxyShared.ObjectOrNull(const Value: IJSObject): TJSValue;
begin
  if Assigned(Value) then
    Result := TJSValue.CreateObject(Value)
  else
    Result := TJSValue.CreateNull;
end;

class function TJSProxyShared.ObjectOrUndefined(const Value: IJSObject): TJSValue;
begin
  if Assigned(Value) then
    Result := TJSValue.CreateObject(Value)
  else
    Result := TJSValue.CreateUndefined;
end;

class function TJSProxyShared.ToDefinition(const Descriptor: TJSPropertyDescriptor): TJSPropertyDefinition;
begin
  Result := Default(TJSPropertyDefinition);
  Result.HasEnumerable := True;
  Result.Enumerable := Descriptor.Enumerable;
  Result.HasConfigurable := True;
  Result.Configurable := Descriptor.Configurable;

  if Descriptor.IsAccessor then
  begin
    Result.HasGetter := True;
    Result.Getter := Descriptor.Getter;
    Result.HasSetter := True;
    Result.Setter := Descriptor.Setter;
    Exit;
  end;

  Result.HasValue := True;
  Result.Value := Descriptor.Value;
  Result.HasWritable := True;
  Result.Writable := Descriptor.Writable;
end;

class function TJSProxyShared.HoldsOnlyItsTargets(const Core: TJSProxyCore): Boolean;
begin
  Result := (Assigned(Core) and Core.HoldsOnlyItsTargets);
end;

class procedure TJSProxyShared.DetachTargets(const Core: TJSProxyCore; const Pending: TList<IJSObject>);
begin
  if HoldsOnlyItsTargets(Core) then
    Core.DetachTargets(Pending);
end;

class procedure TJSProxyShared.Revoke(const Core: TJSProxyCore);
begin
  if Assigned(Core) then
    Core.Revoke;
end;

class function TJSProxyShared.StringKeys(const Keys: TArray<TJSPropertyKey>): TArray<string>;
begin
  const Names = TList<string>.Create;
  try
    for var Key in Keys do
    begin
      if not Key.IsSymbol then
        Names.Add(Key.Text);
    end;

    Result := Names.ToArray;
  finally
    Names.Free;
  end;
end;

class function TJSProxyShared.SymbolKeys(const Keys: TArray<TJSPropertyKey>): TArray<TJSPropertyKey>;
begin
  const Names = TList<TJSPropertyKey>.Create;
  try
    for var Key in Keys do
    begin
      if Key.IsSymbol then
        Names.Add(Key);
    end;

    Result := Names.ToArray;
  finally
    Names.Free;
  end;
end;

class function TJSProxyShared.InheritedAccessor(const Proxy: IJSProxy;
                                                const Name: TJSPropertyKey): TJSPropertyDescriptor;
begin
  const Getter = TJSFunction.CreateNative(INHERITED_ACCESSOR,
    function(const This: IJSObject; const Args: TArray<TJSValue>): TJSValue
    begin
      const Receiver = TJSProxyShared.ObjectOrUndefined(This);

      Result := Proxy.GetWithReceiver(Name, Receiver);
    end);

  const Setter = TJSFunction.CreateNative(INHERITED_ACCESSOR,
    function(const This: IJSObject; const Args: TArray<TJSValue>): TJSValue
    begin
      const AssignedValue = TJSArrayLike.Argument(Args, 0);
      const Receiver = TJSProxyShared.ObjectOrUndefined(This);
      const IsAssigned = Proxy.SetWithReceiver(Name, AssignedValue, Receiver);
      Result := TJSValue.CreateBoolean(IsAssigned);
    end);

  Result := Default(TJSPropertyDescriptor);
  Result.IsAccessor := True;
  Result.Enumerable := True;
  Result.Configurable := True;
  Result.Getter := TJSValue.CreateObject(Getter);
  Result.Setter := TJSValue.CreateObject(Setter);
end;

class procedure TJSProxyShared.DefineOrRaise(const Core: TJSProxyCore; const Name: TJSPropertyKey;
                                             const Definition: TJSPropertyDefinition);
begin
  if not Core.DefineOwnProperty(Name, Definition) then
    raise TJSErrorFactory.CannotRedefineProperty(Name.Text);
end;

class function TJSProxyShared.TestIntegrity(const Core: TJSProxyCore; const Level: TJSIntegrityLevel): Boolean;
begin
  if Core.IsExtensible then
    Exit(False);

  for var Key in Core.OwnKeys do
  begin
    var Descriptor: TJSPropertyDescriptor;
    if not Core.TryGetOwnProperty(Key, Descriptor) then
      Continue;

    if Descriptor.Configurable then
      Exit(False);

    const IsWritableData = (Level = TJSIntegrityLevel.Frozen) and (not Descriptor.IsAccessor) and
                           Descriptor.Writable;
    if IsWritableData then
      Exit(False);
  end;

  Result := True;
end;

class procedure TJSProxyShared.SetIntegrity(const Core: TJSProxyCore; const Level: TJSIntegrityLevel);
begin
  if not Core.TryPreventExtensions then
    raise TJSErrorFactory.TypeError(PREVENT_FAILED);

  for var Key in Core.OwnKeys do
  begin
    var Definition := Default(TJSPropertyDefinition);
    Definition.HasConfigurable := True;

    const IsFrozenLevel = (Level = TJSIntegrityLevel.Frozen);
    if IsFrozenLevel then
    begin
      var Descriptor: TJSPropertyDescriptor;
      if not Core.TryGetOwnProperty(Key, Descriptor) then
        Continue;

      Definition.HasWritable := not Descriptor.IsAccessor;
    end;

    DefineOrRaise(Core, Key, Definition);
  end;
end;

{ TJSProxyObject }

constructor TJSProxyObject.Create(const Core: TJSProxyCore);
begin
  inherited Create;
  LooksUpOwnPropertiesInMap := False;

  FProxyRef := Core;
  FCore := Core;
end;

destructor TJSProxyObject.Destroy;
begin
  ReleaseNestedIteratively;
  inherited;
end;

function TJSProxyObject.SelfValue: TJSValue;
begin
  Result := TJSValue.CreateObject(Self);
end;

procedure TJSProxyObject.EnumerateHeapReferences(const Visit: TJSHeapVisitor);
begin
  inherited;
  const Handler = FCore.GetProxyHandler;

  ReportReference(Visit, FCore.GetProxyTarget);
  ReportReference(Visit, Handler);
  ReportReference(Visit, FCore.Runtime);
end;

procedure TJSProxyObject.ReleaseReferences;
begin
  TJSProxyShared.Revoke(FCore);
  inherited;
end;

function TJSProxyObject.HoldsNested: Boolean;
begin
  Result := (TJSProxyShared.HoldsOnlyItsTargets(FCore) or inherited HoldsNested);
end;

procedure TJSProxyObject.DetachNested(const Pending: TList<IJSObject>);
begin
  TJSProxyShared.DetachTargets(FCore, Pending);
  inherited DetachNested(Pending);
end;

function TJSProxyObject.StoresAllPropertiesInMap: Boolean;
begin
  Result := False;
end;

function TJSProxyObject.LookupOwn(const Name: TJSPropertyKey;
                                  out Descriptor: TJSPropertyDescriptor): TJSOwnLookup;
begin
  Result := TJSOwnLookup.Delegated;
end;

function TJSProxyObject.GetPrototype: IJSObject;
begin
  if not Assigned(FCore) then
    Exit(inherited GetPrototype);

  Result := FCore.GetPrototypeOf;
end;

procedure TJSProxyObject.SetPrototype(const Value: IJSObject);
begin
  if not Assigned(FCore) then
  begin
    inherited;
    Exit;
  end;

  FCore.AssignPrototype(Value);
end;

function TJSProxyObject.HasProperty(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.HasProperty(Name);
end;

function TJSProxyObject.GetProperty(const Name: TJSPropertyKey): TJSValue;
begin
  Result := FCore.GetWithReceiver(Name, SelfValue);
end;

procedure TJSProxyObject.SetProperty(const Name: TJSPropertyKey; const Value: TJSValue);
begin
  FCore.SetWithReceiver(Name, Value, SelfValue);
end;

procedure TJSProxyObject.DeleteProperty(const Name: TJSPropertyKey);
begin
  FCore.DeleteOwnProperty(Name);
end;

function TJSProxyObject.IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.IsPropertyConfigurable(Name);
end;

function TJSProxyObject.GetOwnPropertyNames: TArray<string>;
begin
  Result := TJSProxyShared.StringKeys(FCore.OwnKeys);
end;

function TJSProxyObject.GetOwnSymbolKeysInCreationOrder: TArray<TJSPropertyKey>;
begin
  Result := TJSProxyShared.SymbolKeys(FCore.OwnKeys);
end;

function TJSProxyObject.IsFrozen: Boolean;
begin
  Result := TJSProxyShared.TestIntegrity(FCore, TJSIntegrityLevel.Frozen);
end;

function TJSProxyObject.IsSealed: Boolean;
begin
  Result := TJSProxyShared.TestIntegrity(FCore, TJSIntegrityLevel.Sealed);
end;

function TJSProxyObject.IsExtensible: Boolean;
begin
  Result := FCore.IsExtensible;
end;

procedure TJSProxyObject.Freeze;
begin
  TJSProxyShared.SetIntegrity(FCore, TJSIntegrityLevel.Frozen);
end;

procedure TJSProxyObject.Seal;
begin
  TJSProxyShared.SetIntegrity(FCore, TJSIntegrityLevel.Sealed);
end;

procedure TJSProxyObject.PreventExtensions;
begin
  FCore.RequirePreventExtensions;
end;

function TJSProxyObject.GetOwnPropertyDescriptor(const Name: TJSPropertyKey): TJSPropertyDescriptor;
begin
  Result := FCore.OwnPropertyDescriptorOrDefault(Name);
end;

function TJSProxyObject.HasOwnProperty(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.HasOwnProperty(Name);
end;

procedure TJSProxyObject.DefineProperty(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor);
begin
  if not Assigned(FCore) then
  begin
    inherited;
    Exit;
  end;

  FCore.DefineFromDescriptor(Name, Descriptor);
end;

function TJSProxyObject.DefineOwnProperty(const Name: TJSPropertyKey; const Definition: TJSPropertyDefinition): Boolean;
begin
  Result := FCore.DefineOwnProperty(Name, Definition);
end;

function TJSProxyObject.IsInvalidIndexKey(const Name: TJSPropertyKey): Boolean;
begin
  Result := False;
end;

function TJSProxyObject.TryGetPropertyDescriptor(const Name: TJSPropertyKey;
                                                 out Descriptor: TJSPropertyDescriptor): Boolean;
begin
  Descriptor := TJSProxyShared.InheritedAccessor(FProxyRef, Name);
  Result := True;
end;

{ TJSProxyFunction }

constructor TJSProxyFunction.Create(const Core: TJSProxyCore; const IsConstructorTarget: Boolean);
begin
  inherited CreateNative(EMPTY_FUNCTION_NAME, nil);
  LooksUpOwnPropertiesInMap := False;

  NativeFunction :=
    function(const This: IJSObject; const Args: TArray<TJSValue>): TJSValue
    begin
      Result := FCore.Call(This, Args);
    end;

  FProxyRef := Core;
  FCore := Core;
  IsConstructor := IsConstructorTarget;
end;

destructor TJSProxyFunction.Destroy;
begin
  ReleaseNestedIteratively;
  inherited;
end;

function TJSProxyFunction.SelfValue: TJSValue;
begin
  Result := TJSValue.CreateObject(Self);
end;

function TJSProxyFunction.ConstructWith(const Args: TArray<TJSValue>; const NewTarget: IJSFunction): TJSValue;
begin
  if Assigned(NewTarget) then
  begin
    Result := FCore.Construct(Args, NewTarget);
    Exit;
  end;

  Result := FCore.Construct(Args, Self);
end;

procedure TJSProxyFunction.ReleaseReferences;
begin
  TJSProxyShared.Revoke(FCore);
  inherited;
end;

function TJSProxyFunction.HoldsNested: Boolean;
begin
  Result := (TJSProxyShared.HoldsOnlyItsTargets(FCore) or inherited HoldsNested);
end;

procedure TJSProxyFunction.DetachNested(const Pending: TList<IJSObject>);
begin
  TJSProxyShared.DetachTargets(FCore, Pending);
  inherited DetachNested(Pending);
end;

function TJSProxyFunction.StoresAllPropertiesInMap: Boolean;
begin
  Result := False;
end;

function TJSProxyFunction.LookupOwn(const Name: TJSPropertyKey;
                                    out Descriptor: TJSPropertyDescriptor): TJSOwnLookup;
begin
  Result := TJSOwnLookup.Delegated;
end;

function TJSProxyFunction.GetPrototype: IJSObject;
begin
  if not Assigned(FCore) then
    Exit(inherited GetPrototype);

  Result := FCore.GetPrototypeOf;
end;

procedure TJSProxyFunction.SetPrototype(const Value: IJSObject);
begin
  if not Assigned(FCore) then
  begin
    inherited;
    Exit;
  end;

  FCore.AssignPrototype(Value);
end;

function TJSProxyFunction.HasProperty(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.HasProperty(Name);
end;

function TJSProxyFunction.GetProperty(const Name: TJSPropertyKey): TJSValue;
begin
  Result := FCore.GetWithReceiver(Name, SelfValue);
end;

procedure TJSProxyFunction.SetProperty(const Name: TJSPropertyKey; const Value: TJSValue);
begin
  FCore.SetWithReceiver(Name, Value, SelfValue);
end;

procedure TJSProxyFunction.DeleteProperty(const Name: TJSPropertyKey);
begin
  FCore.DeleteOwnProperty(Name);
end;

function TJSProxyFunction.IsPropertyConfigurable(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.IsPropertyConfigurable(Name);
end;

function TJSProxyFunction.GetOwnPropertyNames: TArray<string>;
begin
  Result := TJSProxyShared.StringKeys(FCore.OwnKeys);
end;

function TJSProxyFunction.GetOwnSymbolKeysInCreationOrder: TArray<TJSPropertyKey>;
begin
  Result := TJSProxyShared.SymbolKeys(FCore.OwnKeys);
end;

function TJSProxyFunction.IsFrozen: Boolean;
begin
  Result := TJSProxyShared.TestIntegrity(FCore, TJSIntegrityLevel.Frozen);
end;

function TJSProxyFunction.IsSealed: Boolean;
begin
  Result := TJSProxyShared.TestIntegrity(FCore, TJSIntegrityLevel.Sealed);
end;

function TJSProxyFunction.IsExtensible: Boolean;
begin
  Result := FCore.IsExtensible;
end;

procedure TJSProxyFunction.Freeze;
begin
  TJSProxyShared.SetIntegrity(FCore, TJSIntegrityLevel.Frozen);
end;

procedure TJSProxyFunction.Seal;
begin
  TJSProxyShared.SetIntegrity(FCore, TJSIntegrityLevel.Sealed);
end;

procedure TJSProxyFunction.PreventExtensions;
begin
  FCore.RequirePreventExtensions;
end;

function TJSProxyFunction.GetOwnPropertyDescriptor(const Name: TJSPropertyKey): TJSPropertyDescriptor;
begin
  Result := FCore.OwnPropertyDescriptorOrDefault(Name);
end;

function TJSProxyFunction.HasOwnProperty(const Name: TJSPropertyKey): Boolean;
begin
  Result := FCore.HasOwnProperty(Name);
end;

procedure TJSProxyFunction.DefineProperty(const Name: TJSPropertyKey; const Descriptor: TJSPropertyDescriptor);
begin
  if not Assigned(FCore) then
  begin
    inherited;
    Exit;
  end;

  FCore.DefineFromDescriptor(Name, Descriptor);
end;

function TJSProxyFunction.DefineOwnProperty(const Name: TJSPropertyKey;
                                            const Definition: TJSPropertyDefinition): Boolean;
begin
  Result := FCore.DefineOwnProperty(Name, Definition);
end;

function TJSProxyFunction.IsInvalidIndexKey(const Name: TJSPropertyKey): Boolean;
begin
  Result := False;
end;

function TJSProxyFunction.TryGetPropertyDescriptor(const Name: TJSPropertyKey;
                                                   out Descriptor: TJSPropertyDescriptor): Boolean;
begin
  Descriptor := TJSProxyShared.InheritedAccessor(FProxyRef, Name);
  Result := True;
end;

{ TJSProxyFactory }

class function TJSProxyFactory.CreateProxy(const Runtime: IJSProxyRuntime; const Target: IJSObject;
                                           const Handler: IJSObject): IJSObject;
begin
  const Core = TJSProxyCore.Create(Runtime, Target, Handler);

  const TargetFunction = Core.TargetFunction;
  if Assigned(TargetFunction) then
    Result := TJSProxyFunction.Create(Core, TargetFunction.IsConstructor)
  else
    Result := TJSProxyObject.Create(Core);
end;

end.
