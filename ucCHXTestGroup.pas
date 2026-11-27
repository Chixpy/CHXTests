unit ucCHXTestGroup;
{< Unit of cCHXTestGroup.

  The test engine. A `cCHXTestGroup` descendant holds test cases (its
  published, parameterless methods), child groups and writers, and runs them
  while reporting events through the writers.

  Assertions (`Must*` and `May*` methods) live in `cCHXTestGroup` itself, so a
  test case only has to call them. The generic comparison assertions are
  generated from `ucCHXTestGroup.inc`.

  Basic flow:

  ```
  MainTest := cTestCases.Create('MainTest');
  MainTest.AddWriter(cCHXTWConsole);
  ExitCode := MainTest.RunAllCases;
  MainTest.Free;
  ```

  @seealso(ucCHXTestWriter)
  @seealso(utCHXTestResults)

  © 2026 Chixpy https://github.com/Chixpy
}
{$mode ObjFPC}{$H+}{$inline OFF}{$OPTIMIZATION OFF}
{$MODESWITCH AdvancedRecords}
{$MODESWITCH TypeHelpers}

interface

uses
  Classes, SysUtils, fgl,
  utCHXTestResults, ucCHXTestWriter;

resourcestring
  {< Messages used by assertions and by the result reporting.

    They are plain resourcestrings, so a program can translate them with the
    usual FPC mechanisms.
  }
  rsUnexpectedException = 'Unexpected Exception: %s';
  rsNotTrue = 'Condition is not True';
  rsNotFalse = 'Condition is not False';
  rsEqualFmt = '"%s" = "%s"';
  rsNotEqualFmt = '"%s" <> "%s"';
  rsGreaterFmt = '"%s" > "%s"';
  rsLessFmt = '"%s" < "%s"';
  rsGrtEquFmt = '"%s" => "%s"';
  rsLssEquFmt = '"%s" =< "%s"';
  rsExpectedExceptionFmt = 'Expected exception %s but none was raised';
  rsWrongExceptionFmt = 'Expected exception %s but got %s: %s';
  rsUnexpectedRaiseFmt = 'Unexpected exception %s: %s';
  rsSoftFailuresFmt = 'Soft failures (%d):';
  rsSoftAssertions = 'Soft assertions';

type
  tTestMethod = procedure of object;
  //< Test case method: a published, parameterless method of a test group.

{
  tTestCase
}

  tTestCase = record
  {< Individual test case info.

    The methods of a group are discovered in its constructor and stored as one
    record per case. `TestCases` is a list of records, so read a copy, modify it
    and assign it back to update an entry.
  }
    CaseName : String;
    //< Name of the method and of the case.

    Enabled : Boolean;
    //< Disabled cases are reported as skipped and never called.

    Method : tTestMethod;
    //< Bound method pointer built from the VMT method address.

    TestResults : tCHXTestResults;
    //< Result of the last run of the case.

    class operator =(const aLeft, aRight : tTestCase): Boolean;
    //< Compare case identity: name, enabled flag and bound method.

    class operator <>(const aLeft, aRight : tTestCase): Boolean;
    //< Negation of `=`.
  end;
  pTestCase = ^tTestCase;
  //< Pointer to a case, used while the case runs.

  cTestCaseGenList = specialize TFPGList<tTestCase>;
  cTestCaseList = class(cTestCaseGenList);
  //< List of test cases of one group.

{
  eCHXTestFailed
}

  eCHXTestFailed = class(Exception);
  {< Exception raised by assertions to abort the current case.

    The engine catches it in `RunCase` and reports the case as `rtFailed`. Do
    not raise it directly unless you are writing a custom assertion.
  }

{
  cCHXTestGroup
}
  // Forward declarations, so we don't need another unit.
  cCHXTestGroup = class;
  cCHXTestGroupList = class;
  tCHXTestGroupClass = class of cCHXTestGroup;
  //< Test group class reference, used by `RegisterCHXTestGroup`.

  {$PUSH}
  {$TYPEINFO ON} // or $M+, not actually needed by descendants.
  cCHXTestGroup = class(TPersistent)
  {< Base class for test groups.

    A group owns test cases, child groups and writers. Descendants add their
    cases as **published, parameterless** methods; they are discovered at
    runtime from the VMT by the constructor, so public and private methods are
    ignored.

    The engine calls `RunAllCases` recursively. Groups with `Enabled = False`
    and groups without cases or children are reported as skipped.

    Override `DoBeforeStart`, `DoAfterEnd`, `DoGroupStart`, `DoGroupEnd`,
    `DoCaseStart` or `DoCaseEnd` to run code around the events of this group.
    Writers (`On*` callbacks) are the decoupled alternative.

    @seealso(ucCHXTestWriter)
  }
  private
    FTestName : String;
    FTreeDepth : Cardinal;

    FailedAssert : String;
    //< Name of the assertion or statement that failed in the current case.

    FSoftFailures : TStringList;
    //< Soft failures recorded during the current case.
    FCurrentCase : pTestCase;
    //< Case executing now, if any.

    function SoftFailureMessage : String;
    //< Text listing the soft failures of the current case, with a header.

    function CombinedMessage(const aMessage : String) : String;
    //< Append the soft failure text to `aMessage`, if there is any.

    procedure SetTestName(const aTestName : String);
    procedure SetTreeDepth(const aTreeDepth : Cardinal);
    procedure CopyFrom(const aTest : cCHXTestGroup);
    {< Copy test group properties from `aTest`.

      Removes ownership of writers and childs of `aTest` (by setting
      `OwnsObject` to false, not removing them) and transfers them to `Self`.

      Used to exchange a `cCHXEmptyTestGroup` with an actual implemented test
      group with the same name.
    }

    procedure NotifyBeforeStart;
    //< Forward the before-start event to every attached writer.
    procedure NotifyAfterEnd;
    {< Forward the after-end event and add this group to `NSubGroups`.

      Only the root group receives it, so the final group count includes the
      root itself.
    }
    procedure NotifyGroupStart;
    //< Forward the group start event to every attached writer.
    procedure NotifyGroupEnd;
    //< Forward the group end event to every attached writer.
    procedure NotifyCaseStart(const aCaseResult : tCHXTestResults);
    //< Forward the case start event to every attached writer.
    procedure NotifyCaseEnd(const aCaseResult : tCHXTestResults);
    //< Forward the case end event to every attached writer.
    procedure NotifyCaseInfo(const aCaseResult : tCHXTestResults;
      const Text : String);
    //< Forward persistent information to every attached writer.
    procedure NotifyCaseProgress(const aCaseResult : tCHXTestResults;
      const Text : String; const Percent : Integer);
    //< Forward transient progress to every attached writer.

  protected
    OwnedChilds : cCHXTestGroupList;
    //< Child groups created by class type; they are freed on Destroy.

    OwnedWriters : cCHXTestWriterList;
    //< Writers created by class type; they are freed on Destroy.

    NCaseAsserts : Cardinal;
    //< Number of asserts checked in current case.

    procedure TestResultInit;
    {< Reset `TestResults` for a new run.

      The name, the nesting depth and the counters of the groups and cases
      declared directly by this group are set; the result type is `rtNone`.
    }

    procedure AddCaseSkip(const aCase : pTestCase);
    {< Mark a case as skipped (`rtSkip`, `NSkip = 1`).

      @param(aCase Case being run.)
    }
    procedure AddCaseSuccess(const aCase : pTestCase);
    {< Mark a case as successful (`rtSuccess`, `NSuccess = 1`).

      @param(aCase Case being run.)
    }
    procedure AddCaseFail(const aCase : pTestCase; const Msg: String);
    {< Mark a case as failed (`rtFailed`, `NFailed = 1`).

      The current `FailedAssert` is copied into the case result.

      @param(aCase Case being run.)
      @param(Msg Failure message.)
    }
    procedure AddCaseError(const aCase : pTestCase; const Msg: String);
    {< Mark a case as errored (`rtError`, `NError = 1`).

      The current `FailedAssert` is copied into the case result.

      @param(aCase Case being run.)
      @param(Msg Error message.)
    }

    function CallerAddr(const ParentDepth : SizeInt = 1) : Pointer;
    {< Get the memory address of a parent caller function.

      We can define wich of parents we want to get its address. `0` is the
      caller of `CallerAddr`, `1` is the previous one and so on.

      @param(ParentDepth Parent we want to get its address.)
    }

    procedure DoBeforeStart; virtual;
    //< Called on the root group before the run starts.
    procedure DoAfterEnd; virtual;
    //< Called on the root group after the run ends.
    procedure DoGroupStart; virtual;
    //< Called when this group starts.
    procedure DoGroupEnd; virtual;
    //< Called when this group ends.
    procedure DoCaseStart(const aCaseResult : tCHXTestResults); virtual;
    //< Called before a case of this group runs.
    procedure DoCaseEnd(const aCaseResult : tCHXTestResults); virtual;
    //< Called after a case of this group runs, with its final result.

    procedure MustFail(const Sender : String; const Msg : String;
      ErrAdrs: Pointer);
    {<< Send a Failed Test signal and *exit* current test case method.

      Not intended for a direct call from a test case unless for testing
      purpouses. Surely, there will be a condition before the call to this
      method wich can be asserted by other methods (or create a custom one).

      @param(Sender Sender's name of the fail or failed statement.)
      @param(Msg More detailed fail message.)
      @param(ErrAdrs Address of the failed method. Usually `nil` unless called
        from an assertion method.)
    }

    procedure MayFail(Sender : String; const Msg : String;
      ErrAdrs: Pointer);
    {<< Record a soft failure and continue the current test case method.

      The case keeps running. When it finishes, the recorded failures make the
      case fail unless a hard assertion has already aborted it.

      @param(Sender Sender's name of the fail or failed statement.)
      @param(Msg More detailed fail message.)
      @param(ErrAdrs Address of the failed method. Kept for symmetry with
        `MustFail`; the soft failure is stored with `Sender` and `Msg`.)
    }

  {
    Assertions / Checks / Tests...

    These methods increments the number of assertions made and call `MustFail`
    (only if failed, obviuosly) with more descriptive information (wich can be
    customized too). `ErrAdrs` may be @nil, unless called by another assertion
    methods.
  }

  {
    Boolean and general conditions.

    They raise `eCHXTestFailed` when the condition is not met.
  }
    procedure MustTrue(const Condition : Boolean;
      Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
    {< Check that `Condition` is `True`.

      @param(Condition Condition to check.)
      @param(Sender Name of the failing statement. Defaults to the method.)
      @param(Msg Failure message. Defaults to `rsNotTrue`.)
      @param(ErrAdrs Address of the failed method. `nil` uses the caller.)
    }
    procedure MustFalse(const Condition : Boolean;
      Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
    {< Check that `Condition` is `False`.

      @param(Condition Condition to check.)
      @param(Sender Name of the failing statement. Defaults to the method.)
      @param(Msg Failure message. Defaults to `rsNotFalse`.)
      @param(ErrAdrs Address of the failed method. `nil` uses the caller.)
    }

  {
    Soft assertions: record the failure without aborting the case.
  }
    procedure MayTrue(const Condition : Boolean;
      Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
    {< Soft version of `MustTrue`: record a failure and continue. }
    procedure MayFalse(const Condition : Boolean;
      Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
    {< Soft version of `MustFalse`: record a failure and continue. }

  {
    Exception assertions.
  }
    procedure MustRaise(const Proc : TProcedure;
      const Expected : ExceptClass = nil;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Check that `Proc` raises `Expected` or a subclass of it.

      An `eCHXTestFailed` raised by a `Must*` inside `Proc` is re-raised unless
      it is the expected class, so an inner assertion failure is not hidden.

      @param(Proc Procedure to execute.)
      @param(Expected Exception class expected. Subclasses are accepted.
        `nil` means `Exception`.)
      @param(Sender Sender's name of the fail or failed statement.)

      @param(Msg More detailed fail message. If empty, a message with the
        expected and actual exception is generated.)
      @param(ErrAdrs Address of the failed method. `nil` uses the exception
        address or the caller address.)
    }
    procedure MustRaise(const Proc : tTestMethod;
      const Expected : ExceptClass = nil;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Overload for a method reference; see the previous declaration. }

    procedure MustNotRaise(const Proc : TProcedure;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Check that `Proc` does not raise an exception.

      An `eCHXTestFailed` raised by a `Must*` inside `Proc` is re-raised, so
      the inner assertion failure is reported.

      @param(Proc Procedure to execute.)
      @param(Sender Sender's name of the fail or failed statement.)

      @param(Msg More detailed fail message. If empty, a message with the
        exception class and message is generated.)
      @param(ErrAdrs Address of the failed method. `nil` uses the exception
        address.)
    }
    procedure MustNotRaise(const Proc : tTestMethod;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Overload for a method reference; see the previous declaration. }

    procedure MayRaise(const Proc : TProcedure;
      const Expected : ExceptClass = nil;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Soft version of `MustRaise`: record a failure and continue.

      A missing exception or a different exception is recorded as a soft
      failure. An `eCHXTestFailed` raised by a `Must*` inside `Proc` is
      re-raised unless it is the expected class.
    }
    procedure MayRaise(const Proc : tTestMethod;
      const Expected : ExceptClass = nil;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Overload for a method reference; see the previous declaration. }

    procedure MayNotRaise(const Proc : TProcedure;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Soft version of `MustNotRaise`: record a failure and continue.

      An `eCHXTestFailed` raised by a `Must*` inside `Proc` is re-raised.
    }
    procedure MayNotRaise(const Proc : tTestMethod;
      Sender : String = ''; Msg : String = '';
      ErrAdrs: Pointer = nil); overload;
    {< Overload for a method reference; see the previous declaration. }

  {
    Integers, floats, `Char`, `String`, pointers and instanced classes.

    The generic declaration of the methods is:

    ```
    Procedure <Method>(const Correct, Value : <Type>;
      Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
    ```

    All types have `MustEqual` (`=`) and `MustNotEqual` (`<>`) methods.

    Except `Pointer` and `TObject`, all others have:
      - `MustGreater` (`>`) and `MustLess` (`<`).
      - `MustGrtEqu` (`>=`) and `MustLssEqu` (`<=`).

    Types generated in this unit:

      - `Int64`, `QWord`, `Char`, `String`, `Currency`: equality and order.
      - `Single`, `Double`: `SameValue` with an extra `Sigma` argument, or
        without `Sigma` to use `Default(CustomType)`, instead of `=` and
        `<>`, plus order comparisons.
      - `Pointer`, `TObject`: equality only.

    The float `SameValue` overloads take `(Value, Correct, Sigma)` or
    `(Value, Correct)`; the comparison order does not matter for `Sigma`.

    To be clear: `Value` is the left value and `Correct` is the right one.
    "/Value/ must be greater/less than (or equal to) /Correct/".

    @param(Sender Sender's name of the fail or failed statement.

      If empty, defaults to ` Must[x]` method Name. It's better to write the
      previous statement that failed, if not very long.)

    @param(Msg More detailed fail message. Every method defaults to it's own
      comparison message.

      If not empty, `Msg` will be parsed with
      `Format(Msg, [String(Value), String(Correct)])`. In other words,
      `%0:s` will be `Value` value and `%1:s` as `Correct`.)

    @param(ErrAdrs Address of the failed method. `nil` sets it to the
      caller address. Use `nil` unless called from another assertion method.)
  }
    {$MACRO ON}

    {$PUSH}
    {$DEFINE TestMethodsDecl}   // Add declarations
    {$UNDEF TestMethodsImpl}    // Don't add implementations

    {$DEFINE TestEquMethods}     // Add `=` and `<>`
    {$UNDEF TestSameValueMethods}   // Don't add `SameValue`
    {$DEFINE TestGrtLssMethods}  // Add `<`, `>`, `<=` and `>=`

    {$DEFINE CustomType := Int64}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := QWord}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := Char}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := String}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := Currency}
    {$I 'ucCHXTestGroup.inc'}

    {$UNDEF TestEquMethods}        // Don't add `=` and `<>` (Can cause confusion)
    {$DEFINE TestSameValueMethods} // Add `SameValue`
    {$DEFINE TestGrtLssMethods}    // Add `<`, `>`, `<=` and `>=`

    {$DEFINE CustomType := Single}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := Double}
    {$I 'ucCHXTestGroup.inc'}
    {.$DEFINE CustomType := Extended}
    {.$I 'ucCHXTestGroup.inc'}

    {$DEFINE TestEquMethods}      // Don't add `=` and `<>` (Can cause confusion)
    {$UNDEF TestSameValueMethods} // Add `SameValue`
    {$UNDEF TestGrtLssMethods}    // Add `<`, `>`, `<=` and `>=`

    {$DEFINE CustomType := Pointer}
    {$I 'ucCHXTestGroup.inc'}
    {$DEFINE CustomType := TObject}
    {$I 'ucCHXTestGroup.inc'}

    {$POP}

  public
    TestCases : cTestCaseList;
    {< Cases of this group, in discovery order.

      It is a list of **records**: read a copy, change it and assign it back
      (`TestCases[i] := aCase`).
    }
    TestChilds : cCHXTestGroupList;
    //< Child groups, in the order they were added.

    TestWriters : cCHXTestWriterList;
    //< Writers that receive the events of this group and its cases.

    TestResults : tCHXTestResults;
    //< Aggregated result of the last run of this group.

    Enabled : Boolean;
    //< If `False`, the group is skipped and its children are not visited.

    property TestName : String read FTestName write SetTestName;
    //< Name of the group; it is also copied into `TestResults.TestName`.

    property TreeDepth : Cardinal read FTreeDepth;
    //< Nesting level; `0` for a root group.

    constructor Create(aTestName : String = '');
    {< Create a group and discover its test cases.

      The published, parameterless methods of the class are enumerated from the
      VMT method table and added to `TestCases`, all enabled. Public and
      private methods are ignored.

      @param(aTestName Name of the group. Defaults to `ClassName`.)
    }

    destructor Destroy; override;
    {< Free the cases and the groups and writers owned by this group. }

    procedure AddRegistered;
    {< Add every group registered with `RegisterCHXTestGroup` as a child.

      The registered classes are instantiated with their default name. Call it
      after the group is created, usually in the program's main block.
    }

    function AddChildTest(const aTestClass : tCHXTestGroupClass;
      const aTestName : String = ''): cCHXTestGroup; overload;
    {< Add a Subtest by class type.

      Creates an instance `aTestClass` and returns it. Tests added this way
      ***will be freed on Destroy***. The new child inherits the writers of
      this group.

      Child names containing `.`, `/` or `\` create intermediate
      `cCHXEmptyTestGroup` placeholders, so a tree can be built from names.

      @param(aTestClass Class type inherited from `cCHXTestGroup`.)
      @param(aTestName Custom name for the test group. Defaults to `ClassName`.)
      @returns(Instance of `aTestClass` created (as a `cCHXTestGroup`).)
    }
    procedure AddChildTest(const aTest : cCHXTestGroup;
      aTestName : String = ''); overload;
    {< Add an alredy created instance of a test group as a subtest.

      Tests added this way ***will NOT be freed on Destroy***. The new child
      and its subtree inherit the writers of this group.

      Adding the same instance twice is ignored. When a child with the same
      name already exists, an empty placeholder is replaced; a real group is
      kept and the new one is not added.

      @param(aTest Instance of a class inherited from `cCHXTestGroup`.)
      @param(aTestName Custom name for the test group. Defaults to `ClassName`.)
    }

    function AddWriter(const WriterClass : tCHXTestWriterClass): cCHXTestWriter;
      overload;
    {< Add a test results writer (or listener or observer) by class type.

      Creates an instance of `WriterClass` and returns it. Writers added this
      way ***will be freed on Destroy***. The writer is attached to this group,
      to every current descendant and to the children added later.

      @param(WriterClass Class type inherited from `cCHXTestWriter`.)
      @returns(Instance of `WriterClass` created (as a `cCHXTestWriter`).)
    }
    procedure AddWriter(const Writer : cCHXTestWriter); overload;
    {< Add an instance of a test results writer (or listener or observer).

      Writers added this way ***will NOT be freed on Destroy***. The writer is
      propagated recursively to every descendant and to the children added
      later. Adding the same instance twice is ignored. Adding a writer to a
      child never propagates it to the parent.

      @param(Writer Instance of a class inherited from `cCHXTestWriter`.)
    }
    procedure AddWriters(const WriterList : cCHXTestWriterList);
    {< Add every writer of `WriterList`, skipping the ones already attached.

      Each writer is propagated like `AddWriter`.

      @param(WriterList Writers to attach; they are not freed by this group.)
    }

    function GetCasePos(const aCaseName: String): Integer;
    {< Position of a case in `TestCases`, compared case-insensitively.

      @param(aCaseName Name of the case.)
      @returns(Index of the case, or `-1` when it does not exist.)
    }
    procedure SetCaseEnabled(const aCaseName: string; const aEnabled: Boolean);
    {< Enable or disable a case by name.

      Only the first case with that name is changed; the name comparison is
      case-insensitive.

      @param(aCaseName Name of the case.)
      @param(aEnabled New value for `Enabled`.)
    }

    procedure SendInfo(const Text : String);
    {< Send persistent information from the current case.

      The text is appended to `TestResults.Info`, joined with `LineEnding`.
      If called outside a case, it is appended to the group result instead.
      Writers receive the `OnCaseInfo` callback.
    }
    procedure SendProgress(const Text : String; const Percent : Integer = -1);
    {< Send transient progress from the current case.

      Progress is not stored in `TestResults`; writers receive it through
      `OnCaseProgress`. `Percent` is in the 0..100 range, or -1 when unknown.
    }

    function RunCase(const CaseName : String) : Integer;
    {< Run one case by name.

      Group events are not emitted, so writers only receive the case events.
      The case result is stored back in `TestCases`.

      @param(CaseName Name of the case, compared case-insensitively.)
      @returns(Exit code: `0` success, `1` failure, `2` error. A missing case
        also returns `2`.)
    }
    function RunCase(TestCase : pTestCase) : Integer;
    {< Run one case from a pointer.

      The pointed record is updated in place with the result. Use it when the
      caller already has the case position.

      @param(TestCase Case to run; it must belong to this group.)
      @returns(Exit code: `0` success, `1` failure, `2` error.)
    }
    function RunAllCases : Integer; virtual;
    {< Run every case of this group and of its children, recursively.

      The root group emits the before-start and after-end events; children emit
      only their own test events. Disabled groups and groups without cases or
      children are reported as skipped. The result of the group is the highest
      result of its cases and children.

      @returns(Exit code of the whole run: `0` success, `1` failure, `2` error
        and `3` when nothing was executed.)
    }
  end;
  {$POP}

  cCHXTestGroupGenList = specialize TFPGObjectList<cCHXTestGroup>;
  //< Owning list of test groups.

  cCHXTestGroupList = class(cCHXTestGroupGenList);
  //< List of test groups used for the children of a group.

  cCHXEmptyTestGroup = class(cCHXTestGroup);
  {< Empty group class for filling the tree structure. If a proper test with
    the same name in the same place is added latter, it will we substituted.
  }

{
  Procedure for registering Test Groups wich will added to a test group with
    `AddRegistered` method. Usually these are called in `initialization`
    section of the unit where are implemented.

  They will be created with default properties.
}
  tCHXRegTest = record
    TestName : String;
    //< Name used when the group is instantiated.

    TestClass : tCHXTestGroupClass;
    //< Class to create.
  end;

procedure RegisterCHXTestGroup(const aTGClass : tCHXTestGroupClass;
  aName : String = '');
{< Register a group class for later use with `AddRegistered`.

  Registration is global and done once per name: registering the same name
  again is ignored. The group is created with default properties, so a name
  given here becomes the group name.

  @param(aTGClass Class type inherited from `cCHXTestGroup`.)
  @param(aName Name of the registered group. Defaults to `ClassName`.)

  @seealso(cCHXTestGroup.AddRegistered)
}

var
  CHXRegTests : Array of tCHXRegTest;
  //< Registered test groups, filled by `RegisterCHXTestGroup`.

implementation

uses
  Math;

{
  VMT published method table

  The compiler stores the published method table referenced by the VMT.
  Its count is a DWord at offset 0, but the entries can start after the
  count or after padding, depending on the target ABI. TypInfo's
  TVmtMethodTable relies on FPC_REQUIRES_PROPER_ALIGNMENT for this, which
  does not match every FPC build, so detect the real offset at runtime
  with a tiny probe class.
}
type
  {$M+}
  TVmtMethodProbe = class
  published
    procedure VmtMethodProbe;
  end;
  {$M-}

procedure TVmtMethodProbe.VmtMethodProbe;
begin
end;

var
  VmtMethodEntryOffset : PtrUInt = 0;

function GetVmtMethodEntryOffset : PtrUInt;
var
  MethodTable : PByte;
  Count : DWord;
  ProbeAddress : CodePointer;
  Candidate : CodePointer;
  EntrySize : PtrUInt;
  Offset : PtrUInt;
  i : DWord;
begin
  if VmtMethodEntryOffset <> 0 then
    Exit(VmtMethodEntryOffset);

  // Fallback for the usual packed layout.
  VmtMethodEntryOffset := SizeOf(DWord);

  MethodTable := PByte(PVmt(TVmtMethodProbe)^.vMethodTable);
  if not Assigned(MethodTable) then
    Exit(VmtMethodEntryOffset);

  Count := PDWord(MethodTable)^;
  ProbeAddress := TVmtMethodProbe.MethodAddress('VmtMethodProbe');
  EntrySize := 2 * SizeOf(Pointer);

  if Count > 0 then
    for i := 0 to Count - 1 do
    begin
      Offset := SizeOf(DWord);
      Move(PByte(MethodTable + Offset + i * EntrySize + SizeOf(Pointer))^,
        Candidate, SizeOf(Candidate));
      if Candidate = ProbeAddress then
      begin
        VmtMethodEntryOffset := Offset;
        Break;
      end;

      Offset := 2 * SizeOf(DWord);
      Move(PByte(MethodTable + Offset + i * EntrySize + SizeOf(Pointer))^,
        Candidate, SizeOf(Candidate));
      if Candidate = ProbeAddress then
      begin
        VmtMethodEntryOffset := Offset;
        Break;
      end;
    end;

  Result := VmtMethodEntryOffset;
end;

{
  GetPublishedMethodList

  Enumerate the published methods of a class by walking its VMT method
  table. This is based on FPC's TestUtils.GetMethodList, kept local to
  avoid the fcl-fpcunit dependency.
}
procedure GetPublishedMethodList(aClass : TClass; aList : TStrings);
var
  Vmt : PVmt;
  MethodTable : PByte;
  MethodEntry : PByte;
  MethodNamePtr : PShortString;
  MethodName : ShortString;
  Count : DWord;
  EntryOffset : PtrUInt;
  EntrySize : PtrUInt;
  i : DWord;
  idx : Integer;
begin
  if not Assigned(aList) then Exit;

  aList.Clear;
  EntryOffset := GetVmtMethodEntryOffset;
  EntrySize := 2 * SizeOf(Pointer);
  Vmt := PVmt(aClass);

  while Assigned(Vmt) do
  begin
    MethodTable := PByte(Vmt^.vMethodTable);

    if Assigned(MethodTable) then
    begin
      Count := PDWord(MethodTable)^;
      MethodEntry := MethodTable + EntryOffset;

      if Count > 0 then
        for i := 0 to Count - 1 do
        begin
          Move(MethodEntry^, MethodNamePtr, SizeOf(MethodNamePtr));

          if Assigned(MethodNamePtr) then
          begin
            MethodName := MethodNamePtr^;

            // An overridden method replaces the inherited one.
            idx := aList.IndexOf(MethodName);
            if idx >= 0 then
              aList.Delete(idx);

            aList.Add(MethodName);
          end;

          Inc(MethodEntry, EntrySize);
        end;
    end;

    Vmt := Vmt^.vParent;
  end;
end;

{
  tTestCase
}
class operator tTestCase.=(const aLeft, aRight : tTestCase): Boolean;
begin
  Result := SameText(aLeft.CaseName, aRight.CaseName)
    and (aLeft.Enabled = aRight.Enabled)
    and (TMethod(aLeft.Method).Code = TMethod(aRight.Method).Code)
    and (TMethod(aLeft.Method).Data = TMethod(aRight.Method).Data);
end;

class operator tTestCase.<>(const aLeft, aRight : tTestCase): Boolean;
begin
  Result := not (aLeft = aRight);
end;

{
  cCHXTestGroup
}

procedure cCHXTestGroup.SetTestName(const aTestName : String);
begin
  FTestName := aTestName;
  TestResults.TestName := aTestName;
end;

procedure cCHXTestGroup.CopyFrom(const aTest : cCHXTestGroup);
begin
  // Raw copy to not trigger updating childs with duplicate data
  // Hack: Using private methods of another instance.
  Self.FTestName := aTest.FTestName;
  Self.FTreeDepth := aTest.FTreeDepth;
  Self.OwnedChilds.AddList(aTest.OwnedChilds);
  Self.OwnedWriters.AddList(aTest.OwnedWriters);
  Self.TestCases.AddList(aTest.TestCases);
  Self.TestChilds.AddList(aTest.TestChilds);
  Self.TestWriters.AddList(aTest.TestWriters);
  Self.Enabled := aTest.Enabled;

  // Removing aTest ownership
  aTest.OwnedChilds.FreeObjects := False;
  aTest.OwnedWriters.FreeObjects := False;
end;

procedure cCHXTestGroup.SetTreeDepth(const aTreeDepth : Cardinal);
begin
  FTreeDepth := aTreeDepth;
  TestResults.TreeDepth := aTreeDepth;
end;

procedure cCHXTestGroup.NotifyBeforeStart;
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.ProcessBeforeStart;
end;

procedure cCHXTestGroup.NotifyAfterEnd;
var
  aWriter: cCHXTestWriter;
begin
  Inc(TestResults.NSubGroups); // Adding main test.
  for aWriter in TestWriters do
    aWriter.ProcessAfterEnd(TestResults);
end;

procedure cCHXTestGroup.NotifyGroupStart;
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.ProcessGroupStart(TestResults);
end;

procedure cCHXTestGroup.NotifyGroupEnd;
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.ProcessGroupEnd(TestResults);
end;

procedure cCHXTestGroup.NotifyCaseStart(const aCaseResult : tCHXTestResults);
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.ProcessCaseStart(aCaseResult);
end;

procedure cCHXTestGroup.NotifyCaseEnd(const aCaseResult : tCHXTestResults);
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.ProcessCaseEnd(aCaseResult);
end;

procedure cCHXTestGroup.NotifyCaseInfo(const aCaseResult : tCHXTestResults;
  const Text : String);
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.OnCaseInfo(aCaseResult, Text);
end;

procedure cCHXTestGroup.NotifyCaseProgress(const aCaseResult : tCHXTestResults;
  const Text : String; const Percent : Integer);
var
  aWriter: cCHXTestWriter;
begin
  for aWriter in TestWriters do
    aWriter.OnCaseProgress(aCaseResult, Text, Percent);
end;

procedure cCHXTestGroup.SendInfo(const Text : String);
begin
  if Assigned(FCurrentCase) then
  begin
    if FCurrentCase^.TestResults.Info <> '' then
      FCurrentCase^.TestResults.Info :=
        FCurrentCase^.TestResults.Info + LineEnding;
    FCurrentCase^.TestResults.Info := FCurrentCase^.TestResults.Info + Text;
    NotifyCaseInfo(FCurrentCase^.TestResults, Text);
  end
  else
  begin
    if TestResults.Info <> '' then
      TestResults.Info := TestResults.Info + LineEnding;
    TestResults.Info := TestResults.Info + Text;
    NotifyCaseInfo(TestResults, Text);
  end;
end;

procedure cCHXTestGroup.SendProgress(const Text : String;
  const Percent : Integer);
begin
  if Assigned(FCurrentCase) then
    NotifyCaseProgress(FCurrentCase^.TestResults, Text, Percent)
  else
    NotifyCaseProgress(TestResults, Text, Percent);
end;

procedure cCHXTestGroup.TestResultInit;
begin
  TestResults.Init(Self.TestName);
  TestResults.TreeDepth := Self.TreeDepth;
  TestResults.NOwnedCases := TestCases.Count;
  TestResults.NCases := TestCases.Count;
  TestResults.NSubGroups := TestChilds.Count;
end;

procedure cCHXTestGroup.AddCaseSkip(const aCase : pTestCase);
begin
  aCase^.TestResults.ResultType := rtSkip;
  aCase^.TestResults.NSkip := 1;
end;

procedure cCHXTestGroup.AddCaseSuccess(const aCase : pTestCase);
begin
  aCase^.TestResults.ResultType := rtSuccess;
  aCase^.TestResults.NSuccess := 1;
end;

procedure cCHXTestGroup.AddCaseFail(const aCase : pTestCase; const Msg: String);
begin
  aCase^.TestResults.ResultType := rtFailed;
  aCase^.TestResults.FailedAssert := FailedAssert;
  aCase^.TestResults.Message := Msg;
  aCase^.TestResults.NFailed := 1;
end;

procedure cCHXTestGroup.AddCaseError(const aCase : pTestCase; const Msg: String);
begin
  aCase^.TestResults.ResultType := rtError;
  aCase^.TestResults.FailedAssert := FailedAssert;
  aCase^.TestResults.Message := Msg;
  aCase^.TestResults.NError := 1;
end;

function cCHXTestGroup.CallerAddr(const ParentDepth : SizeInt) : Pointer;
var
  Address : CodePointer;
begin
  if CaptureBacktrace(ParentDepth, 1, @Address) = 1 then
    Result := Address
  else
    Result := nil;
end;

procedure cCHXTestGroup.DoBeforeStart;
begin
  // To be overrided
end;

procedure cCHXTestGroup.DoAfterEnd;
begin
  // To be overrided
end;

procedure cCHXTestGroup.DoGroupStart;
begin
  // To be overrided
end;

procedure cCHXTestGroup.DoGroupEnd;
begin
  // To be overrided
end;

procedure cCHXTestGroup.DoCaseStart(const aCaseResult : tCHXTestResults);
begin
  // To be overrided
end;

procedure cCHXTestGroup.DoCaseEnd(const aCaseResult : tCHXTestResults);
begin
  // To be overrided
end;

procedure cCHXTestGroup.MustFail(const Sender : String; const Msg : String;
  ErrAdrs: Pointer);
begin
  if Sender <> '' then
    FailedAssert := Sender
  else
    FailedAssert := {$I %CURRENTROUTINE%};

  if not Assigned(ErrAdrs) then
    ErrAdrs := CallerAddr;

  raise eCHXTestFailed.Create(Msg) at ErrAdrs;
end;

function cCHXTestGroup.SoftFailureMessage : String;
begin
  Result := '';
  if FSoftFailures.Count = 0 then Exit;

  Result := Format(rsSoftFailuresFmt, [FSoftFailures.Count]) + LineEnding +
    Trim(FSoftFailures.Text);
end;

function cCHXTestGroup.CombinedMessage(const aMessage : String) : String;
begin
  Result := aMessage;
  if FSoftFailures.Count = 0 then Exit;

  if Result <> '' then Result := Result + LineEnding;
  Result := Result + SoftFailureMessage;
end;

procedure cCHXTestGroup.MayFail(Sender : String; const Msg : String;
  ErrAdrs: Pointer);
begin
  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  FailedAssert := Sender;

  if not Assigned(ErrAdrs) then
    ErrAdrs := CallerAddr;

  FSoftFailures.Add(Format('%s: %s', [Sender, Msg]));
end;

procedure cCHXTestGroup.MustTrue(const Condition : Boolean;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Condition then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotTrue;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Msg, ErrAdrs);
end;

procedure cCHXTestGroup.MustFalse(const Condition : Boolean;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if not Condition then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotFalse;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Msg, ErrAdrs);
end;

procedure cCHXTestGroup.MayTrue(const Condition : Boolean;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Condition then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotTrue;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Msg, ErrAdrs);
end;

procedure cCHXTestGroup.MayFalse(const Condition : Boolean;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if not Condition then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotFalse;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Msg, ErrAdrs);
end;

procedure cCHXTestGroup.MustRaise(const Proc : TProcedure;
  const Expected : ExceptClass; Sender, Msg : String; ErrAdrs: Pointer);
var
  ExpectedRaised : Boolean;
  aExpected : ExceptClass;
begin
  Inc(NCaseAsserts);
  ExpectedRaised := False;

  if Assigned(Expected) then
    aExpected := Expected
  else
    aExpected := Exception;

  try
    Proc;
  except
    on E: eCHXTestFailed do
    begin
      if aExpected <> eCHXTestFailed then
        raise;
      ExpectedRaised := True;
    end;
    on E: Exception do
    begin
      if E is aExpected then
        ExpectedRaised := True
      else
      begin
        if Sender = '' then Sender := {$I %CURRENTROUTINE%};
        if Msg = '' then
          Msg := Format(rsWrongExceptionFmt,
            [aExpected.ClassName, E.ClassName, E.Message]);
        if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
        MustFail(Sender, Msg, ErrAdrs);
      end;
    end;
  end;

  if not ExpectedRaised then
  begin
    if Sender = '' then Sender := {$I %CURRENTROUTINE%};
    if Msg = '' then
      Msg := Format(rsExpectedExceptionFmt, [aExpected.ClassName]);
    if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;
    MustFail(Sender, Msg, ErrAdrs);
  end;
end;

procedure cCHXTestGroup.MustRaise(const Proc : tTestMethod;
  const Expected : ExceptClass; Sender, Msg : String; ErrAdrs: Pointer);
var
  ExpectedRaised : Boolean;
  aExpected : ExceptClass;
begin
  Inc(NCaseAsserts);
  ExpectedRaised := False;

  if Assigned(Expected) then
    aExpected := Expected
  else
    aExpected := Exception;

  try
    Proc;
  except
    on E: eCHXTestFailed do
    begin
      if aExpected <> eCHXTestFailed then
        raise;
      ExpectedRaised := True;
    end;
    on E: Exception do
    begin
      if E is aExpected then
        ExpectedRaised := True
      else
      begin
        if Sender = '' then Sender := {$I %CURRENTROUTINE%};
        if Msg = '' then
          Msg := Format(rsWrongExceptionFmt,
            [aExpected.ClassName, E.ClassName, E.Message]);
        if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
        MustFail(Sender, Msg, ErrAdrs);
      end;
    end;
  end;

  if not ExpectedRaised then
  begin
    if Sender = '' then Sender := {$I %CURRENTROUTINE%};
    if Msg = '' then
      Msg := Format(rsExpectedExceptionFmt, [aExpected.ClassName]);
    if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;
    MustFail(Sender, Msg, ErrAdrs);
  end;
end;

procedure cCHXTestGroup.MustNotRaise(const Proc : TProcedure;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);

  try
    Proc;
  except
    on E: eCHXTestFailed do
      raise;
    on E: Exception do
    begin
      if Sender = '' then Sender := {$I %CURRENTROUTINE%};
      if Msg = '' then
        Msg := Format(rsUnexpectedRaiseFmt, [E.ClassName, E.Message]);
      if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
      MustFail(Sender, Msg, ErrAdrs);
    end;
  end;
end;

procedure cCHXTestGroup.MustNotRaise(const Proc : tTestMethod;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);

  try
    Proc;
  except
    on E: eCHXTestFailed do
      raise;
    on E: Exception do
    begin
      if Sender = '' then Sender := {$I %CURRENTROUTINE%};
      if Msg = '' then
        Msg := Format(rsUnexpectedRaiseFmt, [E.ClassName, E.Message]);
      if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
      MustFail(Sender, Msg, ErrAdrs);
    end;
  end;
end;

procedure cCHXTestGroup.MayRaise(const Proc : TProcedure;
  const Expected : ExceptClass; Sender, Msg : String; ErrAdrs: Pointer);
var
  ExpectedRaised : Boolean;
  FailureReported : Boolean;
  aExpected : ExceptClass;
begin
  Inc(NCaseAsserts);
  ExpectedRaised := False;
  FailureReported := False;

  if Assigned(Expected) then
    aExpected := Expected
  else
    aExpected := Exception;

  try
    Proc;
  except
    on E: eCHXTestFailed do
    begin
      if aExpected <> eCHXTestFailed then
        raise;
      ExpectedRaised := True;
    end;
    on E: Exception do
    begin
      if E is aExpected then
        ExpectedRaised := True
      else
      begin
        if Sender = '' then Sender := {$I %CURRENTROUTINE%};
        if Msg = '' then
          Msg := Format(rsWrongExceptionFmt,
            [aExpected.ClassName, E.ClassName, E.Message]);
        if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
        MayFail(Sender, Msg, ErrAdrs);
        FailureReported := True;
      end;
    end;
  end;

  if not ExpectedRaised and not FailureReported then
  begin
    if Sender = '' then Sender := {$I %CURRENTROUTINE%};
    if Msg = '' then
      Msg := Format(rsExpectedExceptionFmt, [aExpected.ClassName]);
    if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;
    MayFail(Sender, Msg, ErrAdrs);
  end;
end;

procedure cCHXTestGroup.MayRaise(const Proc : tTestMethod;
  const Expected : ExceptClass; Sender, Msg : String; ErrAdrs: Pointer);
var
  ExpectedRaised : Boolean;
  FailureReported : Boolean;
  aExpected : ExceptClass;
begin
  Inc(NCaseAsserts);
  ExpectedRaised := False;
  FailureReported := False;

  if Assigned(Expected) then
    aExpected := Expected
  else
    aExpected := Exception;

  try
    Proc;
  except
    on E: eCHXTestFailed do
    begin
      if aExpected <> eCHXTestFailed then
        raise;
      ExpectedRaised := True;
    end;
    on E: Exception do
    begin
      if E is aExpected then
        ExpectedRaised := True
      else
      begin
        if Sender = '' then Sender := {$I %CURRENTROUTINE%};
        if Msg = '' then
          Msg := Format(rsWrongExceptionFmt,
            [aExpected.ClassName, E.ClassName, E.Message]);
        if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
        MayFail(Sender, Msg, ErrAdrs);
        FailureReported := True;
      end;
    end;
  end;

  if not ExpectedRaised and not FailureReported then
  begin
    if Sender = '' then Sender := {$I %CURRENTROUTINE%};
    if Msg = '' then
      Msg := Format(rsExpectedExceptionFmt, [aExpected.ClassName]);
    if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;
    MayFail(Sender, Msg, ErrAdrs);
  end;
end;

procedure cCHXTestGroup.MayNotRaise(const Proc : TProcedure;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);

  try
    Proc;
  except
    on E: eCHXTestFailed do
      raise;
    on E: Exception do
    begin
      if Sender = '' then Sender := {$I %CURRENTROUTINE%};
      if Msg = '' then
        Msg := Format(rsUnexpectedRaiseFmt, [E.ClassName, E.Message]);
      if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
      MayFail(Sender, Msg, ErrAdrs);
    end;
  end;
end;

procedure cCHXTestGroup.MayNotRaise(const Proc : tTestMethod;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);

  try
    Proc;
  except
    on E: eCHXTestFailed do
      raise;
    on E: Exception do
    begin
      if Sender = '' then Sender := {$I %CURRENTROUTINE%};
      if Msg = '' then
        Msg := Format(rsUnexpectedRaiseFmt, [E.ClassName, E.Message]);
      if not Assigned(ErrAdrs) then ErrAdrs := ExceptAddr;
      MayFail(Sender, Msg, ErrAdrs);
    end;
  end;
end;

{$MACRO ON}

{$PUSH}
{$UNDEF TestMethodsDecl}   // Don't add declarations
{$DEFINE TestMethodsImpl}   // Add implementations
{$DEFINE TestGroupClass := cCHXTestGroup}

// Use same defines as in declaration type
{$DEFINE TestEquMethods}      // `=` and `<>`
{$UNDEF TestSameValueMethods} // `SameValueFunc`
{.DEFINE SameValueFunc := <SameValueFunc>}
{$DEFINE TestGrtLssMethods}   // `<`, `>`, `<=` and `>=`

{$DEFINE FToString := IntToStr}
{$DEFINE CustomType := Int64}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE FToString := UIntToStr}
{$DEFINE CustomType := QWord}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE FToString := String}
{$DEFINE CustomType := Char}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE FToString := String}
{$DEFINE CustomType := String}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE FToString := FloatToStr}
{$DEFINE CustomType := Currency}
{$I 'ucCHXTestGroup.inc'}

{$UNDEF TestEquMethods}          // `=` and `<>`
{$DEFINE TestSameValueMethods}   // `SameValueFunc`
{$DEFINE SameValueFunc := Math.SameValue}
{$DEFINE TestGrtLssMethods}      // `<`, `>`, `<=` and `>=`

{$DEFINE CustomType := Single}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE CustomType := Double}
{$I 'ucCHXTestGroup.inc'}
{.$DEFINE CustomType := Extended}
{.$I 'ucCHXTestGroup.inc'}

{$DEFINE TestEquMethods}     // `=` and `<>`
{$UNDEF TestSameValueMethods}   // `SameValueFunc`
{.$DEFINE SameValueFunc := <SameValueFunc>}
{$UNDEF TestGrtLssMethods}  // `<`, `>`, `<=` and `>=`

{$DEFINE FToString := HexStr}
{$DEFINE CustomType := Pointer}
{$I 'ucCHXTestGroup.inc'}
{$DEFINE CustomType := TObject}
{$I 'ucCHXTestGroup.inc'}

{$POP}

constructor cCHXTestGroup.Create(aTestName : String);
var
  MethodList : tStringList;
  aMethodName : String;
  NewTestCase : tTestCase;
  TempMethod : tTestMethod;
begin
  inherited Create;

  if (aTestName = '') then
    aTestName := Self.ClassName;

  TestName := aTestName;
  FTreeDepth := 0;
  Enabled := True;

  TestChilds := cCHXTestGroupList.Create(False);
  OwnedChilds := cCHXTestGroupList.Create(True);
  TestWriters := cCHXTestWriterList.Create(False);
  OwnedWriters := cCHXTestWriterList.Create(True);
  TestCases := cTestCaseList.Create;
  FSoftFailures := TStringList.Create;
  FCurrentCase := nil;

  TestResultInit;

  MethodList := tStringList.Create;
  try
    GetPublishedMethodList(Self.ClassType, MethodList);

    for aMethodName in MethodList do
    begin
      NewTestCase.CaseName := aMethodName;
      TMethod(TempMethod).Code := Self.MethodAddress(aMethodName);
      TMethod(TempMethod).Data := Self;
      NewTestCase.Method := TempMethod;
      NewTestCase.Enabled := True;
      NewTestCase.TestResults.Init(aMethodName);

      TestCases.Add(NewTestCase);
    end;
  finally
    FreeAndNil(MethodList);
  end;
end;

destructor cCHXTestGroup.Destroy;
begin
  FSoftFailures.Free;
  TestCases.Free;
  TestWriters.Free;
  OwnedWriters.Free;
  TestChilds.Free;
  OwnedChilds.Free;
  inherited Destroy;
end;

procedure cCHXTestGroup.AddRegistered;
var
  TestReg : tCHXRegTest;
begin
  for TestReg in CHXRegTests do
    AddChildTest(TestReg.TestClass, TestReg.TestName);
end;

function cCHXTestGroup.AddChildTest(const aTestClass : tCHXTestGroupClass;
  const aTestName : String) : cCHXTestGroup;
begin
  Result := aTestClass.Create;
  OwnedChilds.Add(Result); // Adding to owned child list.
  AddChildTest(Result, aTestName);
end;

procedure cCHXTestGroup.AddChildTest(const aTest : cCHXTestGroup;
  aTestName : String);
var
  aTestChild : cCHXTestGroup;
  ParentTestName : String = '';
  aPos : Integer = 0;
begin
  // Searching Tree structure
  // 'Test1/Test1_1\Test1_1_1.Test1_1_1_1'
  aPos := Pos('.', aTestName);
  if aPos <= 0 then aPos := Pos('/', aTestName);
  if aPos <= 0 then aPos := Pos('\', aTestName);
  if aPos > 0 then
  begin
    ParentTestName := Copy(aTestName, 1, aPos - 1);
    aTestName := Copy(aTestName, aPos + 1);
  end;

  // Parent is this Test, removing it and searching tree structure again.
  if ParentTestName = Self.TestName then
  begin
    aPos := Pos('.', aTestName);
    if aPos <= 0 then aPos := Pos('/', aTestName);
    if aPos <= 0 then aPos := Pos('\', aTestName);
    if aPos > 0 then
    begin
      ParentTestName := Copy(aTestName, 1, aPos - 1);
      aTestName := Copy(aTestName, aPos + 1);
    end;
  end;

  if ParentTestName = '' then // Add to this Test
  begin
    // Checking if there is already the same object.
    for aTestChild in TestChilds do
      if aTestChild = aTest then // Comparing instances.
        Exit;

    // Checking if a child have same name.
    for aTestChild in TestChilds do
    begin
      if SameText(aTestChild.TestName, aTest.TestName) then
      begin
        // if it is an empty Test Group then substitude it with current.
        if aTestChild is cCHXEmptyTestGroup then
        begin
          aTest.CopyFrom(aTestChild);

          // Exchange them
          aPos := TestChilds.Remove(aTestChild);
          TestChilds.Insert(aPos, aTest);

          // Freeing aTestChild if owned
          if OwnedChilds.IndexOf(aTestChild) >= 0 then
          begin
            OwnedChilds.Remove(aTestChild);
            aTestChild.Free;
          end;
        end;
        // Same name but different instance: ignore it to avoid duplicates.
        // It can be in OwnedChilds, but it is not in TestChilds. A future
        // stIgnored state could report it through the writers.
        Exit;
      end;
    end; // for aTestChild in TestChilds

    // Finally, we can add it
    if aTestName = '' then
      aTestName := aTest.ClassName;
    aTest.TestName := aTestName;
    aTest.SetTreeDepth(TreeDepth + 1); // Hack: Private method of another instance
    aTest.AddWriters(Self.TestWriters);
    TestChilds.Add(aTest);
  end
  else // Add to a subtest
  begin
    // Adding to already existing subtest
    for aTestChild in TestChilds do
      if SameText(aTestChild.TestName, ParentTestName) then
      begin
        aTestChild.AddChildTest(aTest, aTestName);
        Exit;
      end;

    // Creating a new owned empty test to add it
    aTestChild := AddChildTest(cCHXEmptyTestGroup, ParentTestName);
    aTestChild.AddChildTest(aTest, aTestName);
  end;
end;

function cCHXTestGroup.AddWriter(const WriterClass : tCHXTestWriterClass)
  : cCHXTestWriter;
var
  aTest : cCHXTestGroup;
begin
  Result := WriterClass.Create; // Creating with default values.
  OwnedWriters.Add(Result); // Adding to owned writers list.
  AddWriter(Result);

  // Adding to childs
  for aTest in TestChilds do
    aTest.AddWriter(Result);
end;

procedure cCHXTestGroup.AddWriter(const Writer : cCHXTestWriter);
var
  aWriter: cCHXTestWriter;
  aTest : cCHXTestGroup;
begin
  // Checking already added.
  for aWriter in TestWriters do
    if aWriter = Writer then // Comparing instances
      Exit;

  TestWriters.Add(Writer);

  // Adding to childs
  for aTest in TestChilds do
    aTest.AddWriter(Writer);
end;

procedure cCHXTestGroup.AddWriters(const WriterList : cCHXTestWriterList);
var
  aWriter: cCHXTestWriter;
begin
  // TestWriters.AddList(WriterList);
  // Adding one by one, so we we will check if already added.
  for aWriter in WriterList do
    AddWriter(aWriter);
end;

function cCHXTestGroup.GetCasePos(const aCaseName: String): Integer;
var
  i : Integer;
begin
  for i := 0 to (TestCases.Count - 1) do
    if CompareText(TestCases[i].CaseName, aCaseName) = 0 then
      Exit(i);
  Result := -1;
end;

procedure cCHXTestGroup.SetCaseEnabled(const aCaseName: string;
  const aEnabled: Boolean);
var
  i : Integer;
  TempCase : tTestCase;
begin
  for i := 0 to (TestCases.Count - 1) do
  begin
    // Future: support regular expressions; then do not stop at the first
    // match.
    if CompareText(TestCases[i].CaseName, aCaseName) = 0 then
    begin
      TempCase := TestCases[i];
      TempCase.Enabled := aEnabled;
      TestCases[i] := TempCase;
      Break;
    end;
  end;
end;

function TestResultExitCode(const aResultType : tCHXTestResultType) : Integer;
{< Convert a test result to a process exit code.

  `0` success, `1` failure, `2` error. Anything below success (skip, start,
  none) maps to a sentinel one step above the highest real code, so it does
  not need to be hardcoded.
}
begin
  Result := Ord(aResultType) - Ord(rtSuccess);
  if Result < 0 then
    Result := Ord(High(tCHXTestResultType)) - Ord(rtSuccess) + 1;
end;

function cCHXTestGroup.RunCase(const CaseName : String) : Integer;
var
  i : Integer;
  aCase : tTestCase;
begin
  i := GetCasePos(CaseName);
  if i = -1 then
  begin
    // No case to report: return an error-like result.
    Result := TestResultExitCode(rtError);
    Exit;
  end;

  aCase := TestCases[i];
  RunCase(@aCase);
  TestCases[i] := aCase;

  Result := TestResultExitCode(aCase.TestResults.ResultType);
end;

function cCHXTestGroup.RunCase(TestCase : pTestCase) : Integer;
var
  PreviousCase : pTestCase;
begin
  PreviousCase := FCurrentCase;
  FCurrentCase := TestCase;

  NCaseAsserts := 0;
  FailedAssert := '';
  FSoftFailures.Clear;

  TestCase^.TestResults.Init(TestCase^.CaseName);
  TestCase^.TestResults.TreeDepth := TestResults.TreeDepth;
  TestCase^.TestResults.ResultType := rtStart;
  TestCase^.TestResults.NOwnedCases := 1;
  DoCaseStart(TestCase^.TestResults);
  NotifyCaseStart(TestCase^.TestResults);

  TestCase^.TestResults.TimeElapsed := GetTickCount64;

  try // try..finally
    if not TestCase^.Enabled then
    begin
      AddCaseSkip(TestCase);
      Exit; // Jump to finally
    end;

    try
      TestCase^.Method(); // Ejecución directa del puntero almacenado
      if FSoftFailures.Count > 0 then
      begin
        FailedAssert := rsSoftAssertions;
        AddCaseFail(TestCase, SoftFailureMessage);
      end
      else
        AddCaseSuccess(TestCase);
    except
      on E: eCHXTestFailed do
      begin
        if (ExceptAddr <> nil) then
          TestCase^.TestResults.BackTrace := Trim(BackTraceStrFunc(ExceptAddr));
        AddCaseFail(TestCase, CombinedMessage(E.Message));
      end;
      on E: Exception do
      begin
        FailedAssert := Format(rsUnexpectedException, [E.ClassName]);
        // Not useful here... it doesn't show the line inside the method...
        // So, don't write backtrace, until a solution is found
        // if (ExceptAddr <> nil) then
        //   TestCase^.TestResults.BackTrace := Trim(BackTraceStrFunc(ExceptAddr));
        AddCaseError(TestCase, CombinedMessage(E.Message));
      end;
    end;
  finally
    TestCase^.TestResults.NAsserts := NCaseAsserts;

    TestCase^.TestResults.TimeElapsed :=
      GetTickCount64 - TestCase^.TestResults.TimeElapsed;

    DoCaseEnd(TestCase^.TestResults);
    NotifyCaseEnd(TestCase^.TestResults);
    FCurrentCase := PreviousCase;
  end;

  Result := TestResultExitCode(TestCase^.TestResults.ResultType);
end;

function cCHXTestGroup.RunAllCases : Integer;
var
  i : Integer;
  aCase : tTestCase;
  aSubTestGroup : cCHXTestGroup;
  IsRootTest : Boolean;
begin
  IsRootTest := TreeDepth = 0;

  if IsRootTest then
  begin
    DoBeforeStart;
    NotifyBeforeStart;
  end;

  TestResultInit;

  TestResults.ResultType := rtStart;
  TestResults.TimeElapsed := GetTickCount64;
  DoGroupStart;
  NotifyGroupStart;

  try
    if not Enabled then
    begin
      TestResults.ResultType := rtSkip;
      Inc(TestResults.NSkippedGroups);
      TestResults.NSkip := TestResults.NSkip + Cardinal(TestCases.Count);
    end
    else if (TestCases.Count = 0) and (TestChilds.Count = 0) then
    begin
      // A group without cases or subtests is reported as skipped.
      TestResults.ResultType := rtSkip;
      Inc(TestResults.NSkippedGroups);
    end
    else
    begin
      // Run a copy and update original
      for i := 0 to TestCases.Count - 1 do
      begin
        aCase := TestCases[i];
        RunCase(@aCase);
        TestResults.AddResult(aCase.TestResults);
        TestCases[i] := aCase;
      end;

      for aSubTestGroup in TestChilds do
      begin
        aSubTestGroup.RunAllCases;
        TestResults.AddResult(aSubTestGroup.TestResults);
      end;
    end;
  finally
    TestResults.TimeElapsed := GetTickCount64 - TestResults.TimeElapsed;
    DoGroupEnd;
    NotifyGroupEnd;

    if IsRootTest then
    begin
      DoAfterEnd;
      NotifyAfterEnd;
    end;
  end;

  Result := TestResultExitCode(TestResults.ResultType);
end;

procedure RegisterCHXTestGroup(const aTGClass : tCHXTestGroupClass;
  aName : String);
var
  TempReg : tCHXRegTest;
begin
  if aName = '' then aName := aTGClass.ClassName;
  for TempReg in CHXRegTests do
    if SameText(TempReg.TestName, aName) then
      Exit;
  SetLength(CHXRegTests, Length(CHXRegTests) + 1);
  CHXRegTests[High(CHXRegTests)].TestName := aName;
  CHXRegTests[High(CHXRegTests)].TestClass := aTGClass;
end;

initialization

finalization

end.
