program ProgressTest;
{< Example of persistent case info and transient progress. }
{$mode ObjFPC}{$H+}{$inline OFF}{$OPTIMIZATION OFF}
{$MODESWITCH FunctionReferences}

uses
  SysUtils, ucCHXTestGroup, ucCHXTWConsole, utCHXTestResults;

const
  ksStartInfo = 'Starting a loop long enough to show how the console ' +
    'writer wraps persistent information while keeping the indentation.';

type

  {$PUSH}
  {$M+}
  cTestCases = class(cCHXTestGroup)
  private
    FIterations : Integer;
  public
    property Iterations : Integer read FIterations write FIterations;
  published
    procedure ExampleProgressLoop;
  end;
  {$POP}

{
  cTestCases
}

procedure cTestCases.ExampleProgressLoop;
var
  i : Integer;
begin
  SendInfo(ksStartInfo);

  for i := 1 to Iterations do
    SendProgress(Format('Step %d of %d', [i, Iterations]),
      (i * 100) div Iterations);

  SendInfo('Loop completed.');
  MustTrue(True);
end;

function IsExpectedResult(const aResults : tCHXTestResults;
  const aInfo : String) : Boolean;
{< Check the results and the persistent information this example produces. }
begin
  Result := (aResults.ResultType = rtSuccess)
    and (aResults.NCases = 1)
    and (aResults.NSuccess = 1)
    and (aResults.NFailed = 0)
    and (aResults.NError = 0)
    and (aResults.NSkip = 0)
    and (aResults.NAsserts = 1)
    and (aInfo = ksStartInfo + LineEnding + 'Loop completed.');
end;

{
  Main program
}

var
  MainTest : cTestCases;
  Console : cCHXTWConsole;
  RunCode : Integer;
  Results : tCHXTestResults;
  Info : String;
  Iterations : Integer;

begin
  Iterations := StrToIntDef(ParamStr(1), 10);
  if Iterations < 1 then Iterations := 10;

  MainTest := cTestCases.Create;
  MainTest.Iterations := Iterations;
  Console := cCHXTWConsole(MainTest.AddWriter(cCHXTWConsole));
  Console.ShowInfo := True;
  Console.ShowProgress := True;
  // We can set ProgressIntervalMS to draw every step and show all of them.
  // Console.ProgressIntervalMS := 0;

  RunCode := MainTest.RunAllCases;
  Results := MainTest.TestResults;
  Info := MainTest.TestCases[0].TestResults.Info;
  MainTest.Free;

  if (RunCode = 0)
    and IsExpectedResult(Results, Info) then
    ExitCode := 0
  else
  begin
    WriteLn('ProgressTest: unexpected results.');
    ExitCode := 1;
  end;
end.
