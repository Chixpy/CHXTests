program SelfTest;
{< Check the test runner itself with small known groups. }
{$mode ObjFPC}{$H+}{$inline OFF}{$OPTIMIZATION OFF}
{$MODESWITCH FunctionReferences}

uses
  SysUtils, fpjson, jsonparser,
  ucCHXTestGroup, ucCHXTestWriter, ucCHXTWConsole, ucCHXTWJSON,
  utCHXTestResults;

type

  EMyBase = class(Exception);
  EMyError = class(EMyBase);
  EMyDerived = class(EMyError);
  EMyOther = class(Exception);

  {$PUSH}
  {$M+}
  cTargetPass = class(cCHXTestGroup)
  published
    procedure CasePass;
  end;

  cTargetFail = class(cCHXTestGroup)
  published
    procedure CaseFail;
  end;

  cTargetError = class(cCHXTestGroup)
  published
    procedure CaseError;
  end;

  cTargetInfoFail = class(cCHXTestGroup)
  published
    procedure CaseInfoFail;
  end;

  cTargetMayPass = class(cCHXTestGroup)
  private
    procedure RaiseMethod;
    procedure NoRaiseMethod;
  published
    procedure CaseMayRaiseExpected;
    procedure CaseMayRaiseDefault;
    procedure CaseMayRaiseDerived;
    procedure CaseMayRaiseMethod;
    procedure CaseMayNotRaiseProc;
    procedure CaseMayNotRaiseMethod;
  end;

  cTargetMayFail = class(cCHXTestGroup)
  private
    procedure InnerMustFail;
  published
    procedure CaseMayRaiseNoException;
    procedure CaseMayRaiseWrongClass;
    procedure CaseMayNotRaiseException;
    procedure CaseMayRaiseInnerFailure;
    procedure CaseMayNotRaiseInnerFailure;
  end;

  cTargetEmpty = class(cCHXTestGroup)
  end;

  cTargetJSONEscape = class(cCHXTestGroup)
  published
    procedure CaseEscape;
  end;

  cSummaryRecorder = class(cCHXTestWriter)
  public
    AfterCalls : Integer;
    SummaryCalls : Integer;
    procedure OnAfterEnd(const TestResult : tCHXTestResults); override;
    procedure WriteSummary; override;
  end;

  cWrapConsole = class(cCHXTWConsole)
  {< Expose the protected wrapping helpers for the self-test. }
  public
    function Cols(const aText : String) : Integer;
    function Wrap(const aText : String;
      const aFirstWidth, aNextWidth : Integer;
      const aFirstPrefix, aNextPrefix : String) : String;
  end;

  cSelfTest = class(cCHXTestGroup)
  private
    procedure CheckCode(const aLabel : String; const aActual,
      aExpected : Integer);
    procedure CheckCount(const aLabel : String; const aActual,
      aExpected : Cardinal);
    procedure CheckResultType(const aLabel : String;
      const aActual, aExpected : tCHXTestResultType);
    procedure CheckText(const aLabel, aActual, aExpected : String);
    procedure CheckContains(const aLabel, aText, aSubText : String);
    function FindCase(const aGroup : cCHXTestGroup;
      const aCaseName : String) : tTestCase;
    function JSONFindGroup(const aGroup : TJSONObject;
      const aPath : String) : TJSONObject;
    function JSONFindCase(const aGroup : TJSONObject;
      const aName : String) : TJSONObject;
    procedure CheckJSONInt(const aLabel : String;
      const aObject : TJSONObject; const aName : String;
      const aExpected : Int64);
    procedure RaiseExpectedMethod;
    procedure NoRaiseMethod;
    procedure InnerMustFail;
  published
    procedure CheckSuccess;
    procedure CheckFailure;
    procedure CheckError;
    procedure CheckEmptyGroup;
    procedure CheckDisabledGroup;
    procedure CheckSkippedCase;
    procedure CheckChildSkips;
    procedure CheckDisabledSubtree;
    procedure CheckFailureCollection;
    procedure CheckSummary;
    procedure CheckConsoleWrap;
    procedure CheckJSONWriter;
    procedure CheckRunCase;
    procedure CheckMustRaise;
    procedure CheckMustNotRaise;
    procedure CheckMayExceptionAssertions;
  end;
  {$POP}

{
  Target groups
}

procedure cTargetPass.CasePass;
begin
  MustTrue(True);
end;

procedure cTargetFail.CaseFail;
begin
  MustTrue(False, 'Intentional failure.');
end;

procedure cTargetError.CaseError;
begin
  raise Exception.Create('Intentional error.');
end;

procedure cTargetInfoFail.CaseInfoFail;
begin
  SendInfo('first info line');
  SendInfo('second info line');
  MustTrue(False, 'Info failure.');
end;

procedure cTargetJSONEscape.CaseEscape;
begin
  SendInfo('quote " and newline' + LineEnding + 'next');
  SendProgress('half', 50);
  MustTrue(False, 'escape fail', 'message with "quotes"');
end;

{
  Exception procedures
}

procedure RaiseExpectedGlobal;
begin
  raise EMyError.Create('expected');
end;

procedure RaiseOtherGlobal;
begin
  raise EMyOther.Create('other');
end;

procedure RaiseDerivedGlobal;
begin
  raise EMyDerived.Create('derived');
end;

procedure NoRaiseGlobal;
begin
end;

{
  Soft exception assertion targets
}

procedure cTargetMayPass.RaiseMethod;
begin
  raise EMyError.Create('method expected');
end;

procedure cTargetMayPass.NoRaiseMethod;
begin
end;

procedure cTargetMayPass.CaseMayRaiseExpected;
begin
  MayRaise(@RaiseExpectedGlobal, EMyError);
end;

procedure cTargetMayPass.CaseMayRaiseDefault;
begin
  MayRaise(@RaiseOtherGlobal);
end;

procedure cTargetMayPass.CaseMayRaiseDerived;
begin
  MayRaise(@RaiseDerivedGlobal, EMyBase);
end;

procedure cTargetMayPass.CaseMayRaiseMethod;
begin
  MayRaise(@RaiseMethod, EMyError);
end;

procedure cTargetMayPass.CaseMayNotRaiseProc;
begin
  MayNotRaise(@NoRaiseGlobal);
end;

procedure cTargetMayPass.CaseMayNotRaiseMethod;
begin
  MayNotRaise(@NoRaiseMethod);
end;

procedure cTargetMayFail.CaseMayRaiseNoException;
begin
  MayRaise(@NoRaiseGlobal, EMyError);
  MustTrue(True, 'continued after MayRaise');
end;

procedure cTargetMayFail.CaseMayRaiseWrongClass;
begin
  MayRaise(@RaiseOtherGlobal, EMyError);
  MustTrue(True, 'continued after wrong exception');
end;

procedure cTargetMayFail.CaseMayNotRaiseException;
begin
  MayNotRaise(@RaiseExpectedGlobal);
  MustTrue(True, 'continued after MayNotRaise');
end;

procedure cTargetMayFail.InnerMustFail;
begin
  MustTrue(False, 'InnerMayFail', 'inner-may-fail');
end;

procedure cTargetMayFail.CaseMayRaiseInnerFailure;
begin
  MayRaise(@InnerMustFail, Exception);
end;

procedure cTargetMayFail.CaseMayNotRaiseInnerFailure;
begin
  MayNotRaise(@InnerMustFail);
end;

{
  cSelfTest
}

procedure cSelfTest.RaiseExpectedMethod;
begin
  raise EMyError.Create('method expected');
end;

procedure cSelfTest.NoRaiseMethod;
begin
end;

procedure cSelfTest.InnerMustFail;
begin
  MustTrue(False, 'InnerMustFail', 'inner-fail');
end;

procedure cSelfTest.CheckCode(const aLabel : String; const aActual,
  aExpected : Integer);
begin
  MustTrue(aActual = aExpected, aLabel,
    Format('%s: got %d, expected %d',
    [aLabel, Int64(aActual), Int64(aExpected)]));
end;

procedure cSelfTest.CheckCount(const aLabel : String; const aActual,
  aExpected : Cardinal);
begin
  MustTrue(aActual = aExpected, aLabel,
    Format('%s: got %d, expected %d',
    [aLabel, Int64(aActual), Int64(aExpected)]));
end;

procedure cSelfTest.CheckResultType(const aLabel : String;
  const aActual, aExpected : tCHXTestResultType);
begin
  MustTrue(aActual = aExpected, aLabel,
    Format('%s: got %d, expected %d',
    [aLabel, Ord(aActual), Ord(aExpected)]));
end;

procedure cSelfTest.CheckText(const aLabel, aActual, aExpected : String);
begin
  MustTrue(aActual = aExpected, aLabel,
    Format('%s: got "%s", expected "%s"',
    [aLabel, aActual, aExpected]));
end;

procedure cSelfTest.CheckContains(const aLabel, aText, aSubText : String);
begin
  MustTrue(Pos(aSubText, aText) > 0, aLabel,
    Format('%s: "%s" not found in "%s"', [aLabel, aSubText, aText]));
end;

function cSelfTest.FindCase(const aGroup : cCHXTestGroup;
  const aCaseName : String) : tTestCase;
var
  i : Integer;
begin
  for i := 0 to aGroup.TestCases.Count - 1 do
  begin
    Result := aGroup.TestCases[i];
    if Result.CaseName = aCaseName then Exit;
  end;

  raise Exception.Create('Case not found: ' + aCaseName);
end;

procedure cSelfTest.CheckSuccess;
var
  Target : cTargetPass;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetPass.Create;
  try
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('success: code', RunCode, 0);
  CheckResultType('success: type', Results.ResultType, rtSuccess);
  CheckCount('success: cases', Results.NCases, 1);
  CheckCount('success: success', Results.NSuccess, 1);
  CheckCount('success: failed', Results.NFailed, 0);
  CheckCount('success: error', Results.NError, 0);
  CheckCount('success: skip', Results.NSkip, 0);
  CheckCount('success: skipped groups', Results.NSkippedGroups, 0);
  CheckCount('success: groups', Results.NSubGroups, 1);
  CheckCount('success: asserts', Results.NAsserts, 1);
end;

procedure cSelfTest.CheckFailure;
var
  Target : cTargetFail;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetFail.Create;
  try
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('failure: code', RunCode, 1);
  CheckResultType('failure: type', Results.ResultType, rtFailed);
  CheckCount('failure: cases', Results.NCases, 1);
  CheckCount('failure: success', Results.NSuccess, 0);
  CheckCount('failure: failed', Results.NFailed, 1);
  CheckCount('failure: error', Results.NError, 0);
  CheckCount('failure: skip', Results.NSkip, 0);
  CheckCount('failure: skipped groups', Results.NSkippedGroups, 0);
  CheckCount('failure: groups', Results.NSubGroups, 1);
  CheckCount('failure: asserts', Results.NAsserts, 1);
end;

procedure cSelfTest.CheckError;
var
  Target : cTargetError;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetError.Create;
  try
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('error: code', RunCode, 2);
  CheckResultType('error: type', Results.ResultType, rtError);
  CheckCount('error: cases', Results.NCases, 1);
  CheckCount('error: success', Results.NSuccess, 0);
  CheckCount('error: failed', Results.NFailed, 0);
  CheckCount('error: error', Results.NError, 1);
  CheckCount('error: skip', Results.NSkip, 0);
  CheckCount('error: skipped groups', Results.NSkippedGroups, 0);
  CheckCount('error: groups', Results.NSubGroups, 1);
  CheckCount('error: asserts', Results.NAsserts, 0);
end;

procedure cSelfTest.CheckEmptyGroup;
var
  Target : cTargetEmpty;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetEmpty.Create;
  try
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('empty: code', RunCode, 3);
  CheckResultType('empty: type', Results.ResultType, rtSkip);
  CheckCount('empty: cases', Results.NCases, 0);
  CheckCount('empty: success', Results.NSuccess, 0);
  CheckCount('empty: failed', Results.NFailed, 0);
  CheckCount('empty: error', Results.NError, 0);
  CheckCount('empty: skip', Results.NSkip, 0);
  CheckCount('empty: skipped groups', Results.NSkippedGroups, 1);
  CheckCount('empty: groups', Results.NSubGroups, 1);
  CheckCount('empty: asserts', Results.NAsserts, 0);
end;

procedure cSelfTest.CheckDisabledGroup;
var
  Target : cTargetPass;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetPass.Create;
  try
    Target.Enabled := False;
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('disabled: code', RunCode, 3);
  CheckResultType('disabled: type', Results.ResultType, rtSkip);
  CheckCount('disabled: cases', Results.NCases, 1);
  CheckCount('disabled: success', Results.NSuccess, 0);
  CheckCount('disabled: failed', Results.NFailed, 0);
  CheckCount('disabled: error', Results.NError, 0);
  CheckCount('disabled: skip', Results.NSkip, 1);
  CheckCount('disabled: skipped groups', Results.NSkippedGroups, 1);
  CheckCount('disabled: groups', Results.NSubGroups, 1);
  CheckCount('disabled: asserts', Results.NAsserts, 0);
end;

procedure cSelfTest.CheckSkippedCase;
var
  Target : cTargetPass;
  Results : tCHXTestResults;
  RunCode : Integer;
begin
  Target := cTargetPass.Create;
  try
    Target.SetCaseEnabled('CasePass', False);
    RunCode := Target.RunAllCases;
    Results := Target.TestResults;
  finally
    Target.Free;
  end;

  CheckCode('skipped case: code', RunCode, 3);
  CheckResultType('skipped case: type', Results.ResultType, rtSkip);
  CheckCount('skipped case: cases', Results.NCases, 1);
  CheckCount('skipped case: success', Results.NSuccess, 0);
  CheckCount('skipped case: failed', Results.NFailed, 0);
  CheckCount('skipped case: error', Results.NError, 0);
  CheckCount('skipped case: skip', Results.NSkip, 1);
  CheckCount('skipped case: skipped groups',
    Results.NSkippedGroups, 0);
  CheckCount('skipped case: groups', Results.NSubGroups, 1);
  CheckCount('skipped case: asserts', Results.NAsserts, 0);
end;

procedure cSelfTest.CheckChildSkips;
var
  Parent : cTargetPass;
  DisabledChild, EmptyChild : cCHXTestGroup;
  ParentResults, DisabledResults, EmptyResults : tCHXTestResults;
  RunCode : Integer;
begin
  Parent := cTargetPass.Create;
  try
    DisabledChild := Parent.AddChildTest(cTargetPass);
    DisabledChild.Enabled := False;
    EmptyChild := Parent.AddChildTest(cTargetEmpty);

    RunCode := Parent.RunAllCases;
    ParentResults := Parent.TestResults;
    DisabledResults := DisabledChild.TestResults;
    EmptyResults := EmptyChild.TestResults;
  finally
    Parent.Free;
  end;

  CheckCode('child skips: code', RunCode, 0);
  CheckResultType('child skips: type', ParentResults.ResultType,
    rtSuccess);
  CheckCount('child skips: cases', ParentResults.NCases, 2);
  CheckCount('child skips: success', ParentResults.NSuccess, 1);
  CheckCount('child skips: failed', ParentResults.NFailed, 0);
  CheckCount('child skips: error', ParentResults.NError, 0);
  CheckCount('child skips: skip', ParentResults.NSkip, 1);
  CheckCount('child skips: skipped groups',
    ParentResults.NSkippedGroups, 2);
  CheckCount('child skips: groups', ParentResults.NSubGroups, 3);
  CheckCount('child skips: asserts', ParentResults.NAsserts, 1);

  CheckResultType('disabled child: type',
    DisabledResults.ResultType, rtSkip);
  CheckCount('disabled child: cases', DisabledResults.NCases, 1);
  CheckCount('disabled child: skip', DisabledResults.NSkip, 1);
  CheckCount('disabled child: skipped groups',
    DisabledResults.NSkippedGroups, 1);

  CheckResultType('empty child: type', EmptyResults.ResultType,
    rtSkip);
  CheckCount('empty child: cases', EmptyResults.NCases, 0);
  CheckCount('empty child: skip', EmptyResults.NSkip, 0);
  CheckCount('empty child: skipped groups',
    EmptyResults.NSkippedGroups, 1);
end;

procedure cSelfTest.CheckDisabledSubtree;
var
  Parent : cTargetPass;
  DisabledChild, GrandChild : cCHXTestGroup;
  ParentResults, DisabledResults, GrandResults : tCHXTestResults;
  RunCode : Integer;
begin
  Parent := cTargetPass.Create;
  try
    DisabledChild := Parent.AddChildTest(cTargetPass);
    GrandChild := DisabledChild.AddChildTest(cTargetPass);
    DisabledChild.Enabled := False;

    RunCode := Parent.RunAllCases;
    ParentResults := Parent.TestResults;
    DisabledResults := DisabledChild.TestResults;
    GrandResults := GrandChild.TestResults;
  finally
    Parent.Free;
  end;

  CheckCode('disabled subtree: code', RunCode, 0);
  CheckResultType('disabled subtree: type',
    ParentResults.ResultType, rtSuccess);
  CheckCount('disabled subtree: cases', ParentResults.NCases, 2);
  CheckCount('disabled subtree: skip', ParentResults.NSkip, 1);
  CheckCount('disabled subtree: skipped groups',
    ParentResults.NSkippedGroups, 1);
  CheckCount('disabled subtree: disabled skip',
    DisabledResults.NSkip, 1);
  CheckCount('disabled subtree: disabled groups',
    DisabledResults.NSkippedGroups, 1);
  CheckResultType('disabled subtree: grandchild type',
    GrandResults.ResultType, rtNone);
  CheckCount('disabled subtree: grandchild skip',
    GrandResults.NSkip, 0);
  CheckCount('disabled subtree: grandchild groups',
    GrandResults.NSkippedGroups, 0);
end;

procedure cSelfTest.CheckFailureCollection;
var
  Root : cCHXTestGroup;
  Writer : cCHXTestWriter;
  aFailure : tCHXTestFailure;
begin
  Root := cCHXTestGroup.Create('Root');
  try
    Writer := Root.AddWriter(cCHXTestWriter);
    Root.AddChildTest(cTargetFail, 'ChildFail');
    Root.AddChildTest(cTargetError, 'ChildError');
    Root.AddChildTest(cTargetInfoFail, 'ChildInfo');

    CheckCode('collection: code', Root.RunAllCases, 2);
    CheckCount('collection: failures', Writer.Failures.Count, 3);

    aFailure := Writer.Failures[0];
    CheckText('collection: path 0', aFailure.TestPath,
      'Root.ChildFail');
    CheckText('collection: case 0', aFailure.CaseName, 'CaseFail');
    CheckResultType('collection: type 0', aFailure.ResultType,
      rtFailed);
    CheckText('collection: assert 0', aFailure.FailedAssert,
      'Intentional failure.');
    CheckText('collection: message 0', aFailure.Message, rsNotTrue);

    aFailure := Writer.Failures[1];
    CheckText('collection: path 1', aFailure.TestPath,
      'Root.ChildError');
    CheckText('collection: case 1', aFailure.CaseName, 'CaseError');
    CheckResultType('collection: type 1', aFailure.ResultType,
      rtError);
    CheckContains('collection: message 1', aFailure.Message,
      'Intentional error.');

    aFailure := Writer.Failures[2];
    CheckText('collection: path 2', aFailure.TestPath,
      'Root.ChildInfo');
    CheckText('collection: case 2', aFailure.CaseName, 'CaseInfoFail');
    CheckResultType('collection: type 2', aFailure.ResultType,
      rtFailed);
    CheckText('collection: info 2', aFailure.Info,
      'first info line' + LineEnding + 'second info line');
  finally
    Root.Free;
  end;
end;

procedure cSummaryRecorder.OnAfterEnd(
  const TestResult : tCHXTestResults);
begin
  Inc(AfterCalls);
end;

procedure cSummaryRecorder.WriteSummary;
begin
  Inc(SummaryCalls);
end;

function cWrapConsole.Cols(const aText : String) : Integer;
begin
  Result := Columns(aText);
end;

function cWrapConsole.Wrap(const aText : String;
  const aFirstWidth, aNextWidth : Integer;
  const aFirstPrefix, aNextPrefix : String) : String;
begin
  Result := WrapText(aText, aFirstWidth, aNextWidth,
    aFirstPrefix, aNextPrefix);
end;

procedure cSelfTest.CheckConsoleWrap;
var
  aConsole : cWrapConsole;
begin
  aConsole := cWrapConsole.Create;
  try
    CheckCode('wrap: default width', aConsole.TextWidth, 80);
    CheckCode('wrap: default interval', aConsole.ProgressIntervalMS, 250);

    CheckCode('wrap: ascii columns', aConsole.Cols('abc'), 3);
    CheckCode('wrap: utf8 columns', aConsole.Cols('áé'), 2);
    CheckCode('wrap: emoji columns', aConsole.Cols('⚠️'), 1);
    CheckCode('wrap: indent columns', aConsole.Cols('  ┆ '), 4);

    CheckText('wrap: empty',
      aConsole.Wrap('', 10, 10, '', '>'), '');
    CheckText('wrap: short',
      aConsole.Wrap('uno dos', 10, 10, '', '>'), 'uno dos');
    CheckText('wrap: words',
      aConsole.Wrap('uno dos tres cuatro', 7, 7, '', '>'),
      'uno dos' + LineEnding + '>tres' + LineEnding + '>cuatro');
    CheckText('wrap: repeated spaces',
      aConsole.Wrap('aa  bbb', 3, 3, '', '>'),
      'aa' + LineEnding + '>bbb');
    CheckText('wrap: prefixes',
      aConsole.Wrap('uno dos tres', 7, 7, '  ', '    '),
      '  uno dos' + LineEnding + '    tres');
    CheckText('wrap: existing breaks',
      aConsole.Wrap('a' + LineEnding + 'b', 10, 10, '', '>'),
      'a' + LineEnding + '>b');
    CheckText('wrap: long word',
      aConsole.Wrap('abcdefghij', 4, 4, '', '>'),
      'abcd' + LineEnding + '>efgh' + LineEnding + '>ij');
    CheckText('wrap: utf8 word',
      aConsole.Wrap('áéíóú', 2, 2, '', '>'),
      'áé' + LineEnding + '>íó' + LineEnding + '>ú');
    CheckText('wrap: disabled',
      aConsole.Wrap('uno dos', 0, 0, '', '>'), 'uno dos');
  finally
    aConsole.Free;
  end;
end;

procedure cSelfTest.CheckSummary;
var
  Root : cCHXTestGroup;
  Recorder : cSummaryRecorder;
begin
  Root := cCHXTestGroup.Create('Root');
  Recorder := cSummaryRecorder.Create;
  try
    Recorder.ShowSummary := True;
    Root.AddWriter(Recorder);
    Root.AddChildTest(cTargetFail, 'ChildFail');

    CheckCode('summary: code', Root.RunAllCases, 1);
    CheckCount('summary: after', Recorder.AfterCalls, 1);
    CheckCount('summary: calls', Recorder.SummaryCalls, 1);
    CheckCount('summary: failures', Recorder.Failures.Count, 1);

    Recorder.ShowSummary := False;
    CheckCode('summary: code 2', Root.RunAllCases, 1);
    CheckCount('summary: after 2', Recorder.AfterCalls, 2);
    CheckCount('summary: calls 2', Recorder.SummaryCalls, 1);
    CheckCount('summary: failures 2', Recorder.Failures.Count, 1);
  finally
    Root.Free;
    Recorder.Free;
  end;
end;

function cSelfTest.JSONFindGroup(const aGroup : TJSONObject;
  const aPath : String) : TJSONObject;
var
  aData : TJSONData;
  aGroups : TJSONArray;
  aChild : TJSONObject;
  i : Integer;
begin
  Result := nil;
  if not Assigned(aGroup) then Exit;

  if aGroup.Get('path', '') = aPath then
    Exit(aGroup);

  aData := aGroup.Find('groups', jtArray);
  if not (aData is TJSONArray) then Exit;
  aGroups := TJSONArray(aData);

  for i := 0 to aGroups.Count - 1 do
  begin
    aChild := aGroups.Items[i] as TJSONObject;
    Result := JSONFindGroup(aChild, aPath);
    if Assigned(Result) then Exit;
  end;
end;

function cSelfTest.JSONFindCase(const aGroup : TJSONObject;
  const aName : String) : TJSONObject;
var
  aData : TJSONData;
  aCases : TJSONArray;
  aCase : TJSONObject;
  i : Integer;
begin
  Result := nil;
  if not Assigned(aGroup) then Exit;

  aData := aGroup.Find('cases', jtArray);
  if not (aData is TJSONArray) then Exit;
  aCases := TJSONArray(aData);

  for i := 0 to aCases.Count - 1 do
  begin
    aCase := aCases.Items[i] as TJSONObject;
    if aCase.Get('name', '') = aName then
      Exit(aCase);
  end;
end;

procedure cSelfTest.CheckJSONInt(const aLabel : String;
  const aObject : TJSONObject; const aName : String;
  const aExpected : Int64);
var
  aActual : Int64;
begin
  if not Assigned(aObject) then
  begin
    MustTrue(False, aLabel, 'missing JSON object');
    Exit;
  end;

  aActual := aObject.Get(aName, Int64(-1));
  MustTrue(aActual = aExpected, aLabel,
    Format('%s: got %d, expected %d',
    [aLabel, aActual, aExpected]));
end;

procedure cSelfTest.CheckJSONWriter;
var
  Root : cCHXTestGroup;
  Writer : cCHXTWJSON;
  Data : TJSONData;
  RootObj, Node, Counts, CaseNode : TJSONObject;
  aData : TJSONData;
  aCases : TJSONArray;
  RunCode : Integer;
begin
  Root := cCHXTestGroup.Create('JSONRoot');
  Writer := cCHXTWJSON(Root.AddWriter(cCHXTWJSON));
  try
    Writer.FileName := '';
    Root.AddChildTest(cTargetPass, 'Pass');
    Root.AddChildTest(cTargetFail, 'Fail');
    Root.AddChildTest(cTargetError, 'Error');
    Root.AddChildTest(cTargetInfoFail, 'Info');
    Root.AddChildTest(cTargetEmpty, 'Empty');
    Root.AddChildTest(cTargetJSONEscape, 'Escape');

    RunCode := Root.RunAllCases;
    CheckCode('json: code', RunCode, 2);
    CheckText('json: save error', Writer.SaveError, '');
    CheckContains('json: generator', Writer.Lines.Text,
      '"generator": "CHXTests"');
    CheckContains('json: schema', Writer.Lines.Text,
      '"schemaVersion": 1');
    CheckCode('json: no percent',
      Integer(Pos('"percent"', Writer.Lines.Text)), 0);
    CheckCode('json: no progress',
      Integer(Pos('"progress":', LowerCase(Writer.Lines.Text))), 0);

    Data := nil;
    try
      try
        Data := GetJSON(Writer.Lines.Text);
      except
        on E: Exception do
          MustTrue(False, 'json: parse', E.Message);
      end;

      MustTrue(Data is TJSONObject, 'json: root object');
      if not (Data is TJSONObject) then Exit;
      RootObj := TJSONObject(Data);

      CheckText('json: name', RootObj.Get('name', ''), 'JSONRoot');
      CheckText('json: path', RootObj.Get('path', ''), 'JSONRoot');
      CheckText('json: result', RootObj.Get('result', ''), 'error');

      aData := RootObj.Find('counts', jtObject);
      MustTrue(aData is TJSONObject, 'json: root counts');
      if aData is TJSONObject then
      begin
        Counts := TJSONObject(aData);
        CheckJSONInt('json: asserts', Counts, 'asserts', 4);
        CheckJSONInt('json: cases', Counts, 'cases', 5);
        CheckJSONInt('json: groups', Counts, 'groups', 7);
        CheckJSONInt('json: success', Counts, 'success', 1);
        CheckJSONInt('json: skipped', Counts, 'skipped', 0);
        CheckJSONInt('json: skipped groups',
          Counts, 'skippedGroups', 1);
        CheckJSONInt('json: failed', Counts, 'failed', 3);
        CheckJSONInt('json: errors', Counts, 'errors', 1);
      end;

      Node := JSONFindGroup(RootObj, 'JSONRoot.Fail');
      MustTrue(Assigned(Node), 'json: fail group');
      CaseNode := JSONFindCase(Node, 'CaseFail');
      MustTrue(Assigned(CaseNode), 'json: fail case');
      CheckText('json: fail path', CaseNode.Get('path', ''),
        'JSONRoot.Fail');
      CheckText('json: fail result', CaseNode.Get('result', ''),
        'failed');
      CheckText('json: fail assert',
        CaseNode.Get('failedAssert', ''), 'Intentional failure.');
      CheckText('json: fail message', CaseNode.Get('message', ''),
        rsNotTrue);

      Node := JSONFindGroup(RootObj, 'JSONRoot.Info');
      CaseNode := JSONFindCase(Node, 'CaseInfoFail');
      MustTrue(Assigned(CaseNode), 'json: info case');
      CheckText('json: info', CaseNode.Get('info', ''),
        'first info line' + LineEnding + 'second info line');

      Node := JSONFindGroup(RootObj, 'JSONRoot.Escape');
      CaseNode := JSONFindCase(Node, 'CaseEscape');
      MustTrue(Assigned(CaseNode), 'json: escape case');
      CheckText('json: escape message',
        CaseNode.Get('message', ''), 'message with "quotes"');
      CheckText('json: escape info', CaseNode.Get('info', ''),
        'quote " and newline' + LineEnding + 'next');

      Node := JSONFindGroup(RootObj, 'JSONRoot.Empty');
      MustTrue(Assigned(Node), 'json: empty group');
      CheckText('json: empty result', Node.Get('result', ''), 'skip');
      aData := Node.Find('counts', jtObject);
      MustTrue(aData is TJSONObject, 'json: empty counts');
      if aData is TJSONObject then
      begin
        Counts := TJSONObject(aData);
        CheckJSONInt('json: empty cases', Counts, 'cases', 0);
        CheckJSONInt('json: empty skipped groups',
          Counts, 'skippedGroups', 1);
      end;
      aData := Node.Find('cases', jtArray);
      MustTrue(aData is TJSONArray, 'json: empty case list');
      if aData is TJSONArray then
      begin
        aCases := TJSONArray(aData);
        CheckCount('json: empty case count',
          Cardinal(aCases.Count), 0);
      end;
    finally
      Data.Free;
    end;
  finally
    Root.Free;
  end;
end;

procedure cSelfTest.CheckRunCase;
var
  PassTarget : cTargetPass;
  FailTarget : cTargetFail;
begin
  PassTarget := cTargetPass.Create;
  try
    CheckCode('run case: existing',
      PassTarget.RunCase('casepass'), 0);
    CheckCode('run case: missing',
      PassTarget.RunCase('NoSuchCase'), 2);

    PassTarget.SetCaseEnabled('CasePass', False);
    CheckCode('run case: skipped',
      PassTarget.RunCase('CasePass'), 3);
  finally
    PassTarget.Free;
  end;

  FailTarget := cTargetFail.Create;
  try
    CheckCode('run case: failed',
      FailTarget.RunCase('CaseFail'), 1);
  finally
    FailTarget.Free;
  end;
end;

procedure cSelfTest.CheckMustRaise;
var
  Failed : Boolean;
begin
  MustRaise(@RaiseExpectedGlobal, EMyError);
  MustRaise(@RaiseExpectedMethod, EMyError);
  MustRaise(@RaiseOtherGlobal);
  MustRaise(@RaiseDerivedGlobal, EMyBase);

  Failed := False;
  try
    MustRaise(@NoRaiseGlobal, EMyError);
  except
    on E: eCHXTestFailed do
    begin
      Failed := True;
      MustTrue(Pos('none was raised', E.Message) > 0,
        'MustRaise: no-exception message', E.Message);
    end;
  end;
  MustTrue(Failed, 'MustRaise: no exception should fail');

  Failed := False;
  try
    MustRaise(@RaiseOtherGlobal, EMyError);
  except
    on E: eCHXTestFailed do
    begin
      Failed := True;
      MustTrue(Pos('EMyError', E.Message) > 0,
        'MustRaise: expected class in message', E.Message);
      MustTrue(Pos('EMyOther', E.Message) > 0,
        'MustRaise: actual class in message', E.Message);
      MustTrue(Pos('other', E.Message) > 0,
        'MustRaise: actual text in message', E.Message);
    end;
  end;
  MustTrue(Failed, 'MustRaise: wrong class should fail');

  Failed := False;
  try
    MustRaise(@InnerMustFail, Exception);
  except
    on E: eCHXTestFailed do
    begin
      Failed := True;
      MustTrue(Pos('inner-fail', E.Message) > 0,
        'MustRaise: inner failure', E.Message);
    end;
  end;
  MustTrue(Failed, 'MustRaise: inner failure should re-raise');
end;

procedure cSelfTest.CheckMustNotRaise;
var
  Failed : Boolean;
begin
  MustNotRaise(@NoRaiseGlobal);
  MustNotRaise(@NoRaiseMethod);

  Failed := False;
  try
    MustNotRaise(@RaiseExpectedGlobal);
  except
    on E: eCHXTestFailed do
    begin
      Failed := True;
      MustTrue(Pos('EMyError', E.Message) > 0,
        'MustNotRaise: class in message', E.Message);
      MustTrue(Pos('expected', E.Message) > 0,
        'MustNotRaise: exception text', E.Message);
    end;
  end;
  MustTrue(Failed, 'MustNotRaise: exception should fail');

  Failed := False;
  try
    MustNotRaise(@InnerMustFail);
  except
    on E: eCHXTestFailed do
    begin
      Failed := True;
      MustTrue(Pos('inner-fail', E.Message) > 0,
        'MustNotRaise: inner failure', E.Message);
    end;
  end;
  MustTrue(Failed, 'MustNotRaise: inner failure should re-raise');
end;

procedure cSelfTest.CheckMayExceptionAssertions;
var
  PassTarget : cTargetMayPass;
  FailTarget : cTargetMayFail;
  PassResults, FailResults : tCHXTestResults;
  RunCode : Integer;
  aCase : tTestCase;
begin
  PassTarget := cTargetMayPass.Create;
  try
    RunCode := PassTarget.RunAllCases;
    PassResults := PassTarget.TestResults;
  finally
    PassTarget.Free;
  end;

  CheckCode('may pass: code', RunCode, 0);
  CheckResultType('may pass: type', PassResults.ResultType, rtSuccess);
  CheckCount('may pass: cases', PassResults.NCases, 6);
  CheckCount('may pass: success', PassResults.NSuccess, 6);
  CheckCount('may pass: failed', PassResults.NFailed, 0);
  CheckCount('may pass: error', PassResults.NError, 0);
  CheckCount('may pass: asserts', PassResults.NAsserts, 6);

  FailTarget := cTargetMayFail.Create;
  try
    RunCode := FailTarget.RunAllCases;
    FailResults := FailTarget.TestResults;

    aCase := FindCase(FailTarget, 'CaseMayRaiseNoException');
    CheckResultType('may raise missing: type',
      aCase.TestResults.ResultType, rtFailed);
    CheckText('may raise missing: assert',
      aCase.TestResults.FailedAssert, rsSoftAssertions);
    CheckContains('may raise missing: reason',
      aCase.TestResults.Message, 'Expected exception EMyError');
    CheckContains('may raise missing: soft header',
      aCase.TestResults.Message, 'Soft failures (1):');
    CheckCount('may raise missing: asserts',
      aCase.TestResults.NAsserts, 2);

    aCase := FindCase(FailTarget, 'CaseMayRaiseWrongClass');
    CheckResultType('may raise wrong: type',
      aCase.TestResults.ResultType, rtFailed);
    CheckText('may raise wrong: assert',
      aCase.TestResults.FailedAssert, rsSoftAssertions);
    CheckContains('may raise wrong: expected',
      aCase.TestResults.Message, 'EMyError');
    CheckContains('may raise wrong: actual',
      aCase.TestResults.Message, 'EMyOther');
    CheckContains('may raise wrong: text',
      aCase.TestResults.Message, 'other');
    CheckCount('may raise wrong: asserts',
      aCase.TestResults.NAsserts, 2);

    aCase := FindCase(FailTarget, 'CaseMayNotRaiseException');
    CheckResultType('may not raise: type',
      aCase.TestResults.ResultType, rtFailed);
    CheckText('may not raise: assert',
      aCase.TestResults.FailedAssert, rsSoftAssertions);
    CheckContains('may not raise: class',
      aCase.TestResults.Message, 'EMyError');
    CheckContains('may not raise: text',
      aCase.TestResults.Message, 'expected');
    CheckCount('may not raise: asserts',
      aCase.TestResults.NAsserts, 2);

    aCase := FindCase(FailTarget, 'CaseMayRaiseInnerFailure');
    CheckResultType('may raise inner: type',
      aCase.TestResults.ResultType, rtFailed);
    CheckText('may raise inner: assert',
      aCase.TestResults.FailedAssert, 'InnerMayFail');
    CheckContains('may raise inner: message',
      aCase.TestResults.Message, 'inner-may-fail');
    MustTrue(Pos('Soft failures', aCase.TestResults.Message) = 0,
      'may raise inner: hard failure', aCase.TestResults.Message);
    CheckCount('may raise inner: asserts',
      aCase.TestResults.NAsserts, 2);

    aCase := FindCase(FailTarget, 'CaseMayNotRaiseInnerFailure');
    CheckResultType('may not raise inner: type',
      aCase.TestResults.ResultType, rtFailed);
    CheckText('may not raise inner: assert',
      aCase.TestResults.FailedAssert, 'InnerMayFail');
    CheckContains('may not raise inner: message',
      aCase.TestResults.Message, 'inner-may-fail');
    MustTrue(Pos('Soft failures', aCase.TestResults.Message) = 0,
      'may not raise inner: hard failure', aCase.TestResults.Message);
    CheckCount('may not raise inner: asserts',
      aCase.TestResults.NAsserts, 2);
  finally
    FailTarget.Free;
  end;

  CheckCode('may fail: code', RunCode, 1);
  CheckResultType('may fail: type', FailResults.ResultType, rtFailed);
  CheckCount('may fail: cases', FailResults.NCases, 5);
  CheckCount('may fail: success', FailResults.NSuccess, 0);
  CheckCount('may fail: failed', FailResults.NFailed, 5);
  CheckCount('may fail: error', FailResults.NError, 0);
  CheckCount('may fail: asserts', FailResults.NAsserts, 10);
end;

{
  Main program
}

var
  MainTest : cSelfTest;
  RunCode : Integer;

begin
  MainTest := cSelfTest.Create;
  MainTest.AddWriter(cCHXTWConsole);
  RunCode := MainTest.RunAllCases;
  MainTest.Free;

  // Any non-zero result means the runner did not behave as expected.
  if RunCode = 0 then
    ExitCode := 0
  else
    ExitCode := 1;
end.
