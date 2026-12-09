unit JS4D.LargeStackCall;

interface

uses
  System.SysUtils;

type
  TJSLargeStackCall = class sealed
  private
    type
      TCallState = record
        Work: TFunc<Integer>;
        Outcome: Integer;
        Failure: TObject;
      end;
      PCallState = ^TCallState;

      {$IFDEF MSWINDOWS}
      TStartedThread = THandle;
      {$ELSE}
      TStartedThread = TThreadID;
      {$ENDIF}

    const
      {$IFDEF CPU64BITS}
      RESERVED_STACK_BYTES = 256 * 1024 * 1024;
      {$ELSE}
      RESERVED_STACK_BYTES = 128 * 1024 * 1024;
      {$ENDIF}
      NO_THREAD = 0;
      THREAD_EXIT_CODE = 0;
      {$IFDEF POSIX}
      PTHREAD_SUCCESS = 0;
      {$ENDIF}

    class function StartThread(const State: PCallState): TStartedThread; static;
    class function RunOnThread(Parameter: Pointer): Integer; static;
    class procedure AwaitThread(const Thread: TStartedThread); static;

  public
    class function Run(const Work: TFunc<Integer>): Integer; static;
  end;

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows,
  {$ENDIF}
  {$IFDEF POSIX}
  Posix.SysTypes,
  Posix.Pthread,
  {$ENDIF}
  JS4D.Errors;

{ TJSLargeStackCall }

class function TJSLargeStackCall.Run(const Work: TFunc<Integer>): Integer;
begin
  var State := Default(TCallState);
  State.Work := Work;

  const Thread = StartThread(@State);
  AwaitThread(Thread);

  if Assigned(State.Failure) then
    raise State.Failure;

  Result := State.Outcome;
end;

{$IFDEF MSWINDOWS}
class function TJSLargeStackCall.StartThread(const State: PCallState): TStartedThread;
begin
  var ThreadId: TThreadID;
  Result := BeginThread(nil, RESERVED_STACK_BYTES, RunOnThread, State, STACK_SIZE_PARAM_IS_A_RESERVATION, ThreadId);

  const HasNoThread = (Result = NO_THREAD);
  if HasNoThread then
    raise TJSErrorFactory.StackExhausted;
end;
{$ENDIF}

{$IFDEF POSIX}
class function TJSLargeStackCall.StartThread(const State: PCallState): TStartedThread;
begin
  var Attributes: pthread_attr_t;
  pthread_attr_init(Attributes);
  try
    const HasStackSize = (pthread_attr_setstacksize(Attributes, RESERVED_STACK_BYTES) = PTHREAD_SUCCESS);
    if not HasStackSize then
      raise TJSErrorFactory.StackExhausted;

    const HasThread = (BeginThread(@Attributes, RunOnThread, State, Result) = PTHREAD_SUCCESS);
    if not HasThread then
      raise TJSErrorFactory.StackExhausted;
  finally
    pthread_attr_destroy(Attributes);
  end;
end;
{$ENDIF}

class function TJSLargeStackCall.RunOnThread(Parameter: Pointer): Integer;
begin
  const State = PCallState(Parameter);
  try
    State.Outcome := State.Work();
  except
    State.Failure := TObject(AcquireExceptionObject);
  end;

  Result := THREAD_EXIT_CODE;
end;

{$IFDEF MSWINDOWS}
class procedure TJSLargeStackCall.AwaitThread(const Thread: TStartedThread);
begin
  try
    WaitForSingleObject(Thread, INFINITE);
  finally
    CloseHandle(Thread);
  end;
end;
{$ENDIF}

{$IFDEF POSIX}
class procedure TJSLargeStackCall.AwaitThread(const Thread: TStartedThread);
begin
  var ThreadExitValue: Pointer;
  pthread_join(pthread_t(Thread), ThreadExitValue);
end;
{$ENDIF}

end.
