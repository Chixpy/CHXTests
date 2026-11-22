unit ucCHXTWConsole;
{< Simple test writer for console output with raw text.

  © 2026 Chixpy https://github.com/Chixpy

}
{$mode ObjFPC}{$H+}{$inline OFF}{$OPTIMIZATION OFF}
{$MODESWITCH FunctionReferences}

interface

uses
  Classes, SysUtils, StrUtils, ucCHXTestWriter, utCHXTestResults;

const
  kDefProgInterval = 250; // Milliseconds between progress update.
  ksDefIndent = '  ┆ ';
  {< Default string used as padding. }

  ksDefBeforeStartFmt = '';
  ksDefGroupStartFmt = '%0:s[%17:s] %2:s %13:s (Cases = %6:d Groups = %7:d)';
  ksDefCaseStartFmt = '%0:s%1:s[%17:s] %2:s ';
  ksDefCaseEndFmt =   '%13:s [T=%12:d] (TA=%4:d)';
  ksDefFailMsgFmt =   '%0:s%1:s%1:s%14:s%0:s%1:s%1:s%15:s';
  ksDefBckTrcMsgFmt = '%0:s%1:s%1:s%16:s';
  ksDefGroupEndFmt =   '%0:s[T=%12:d] %2:s %13:s (TA=%4:d TC=%5:d ' +
    '/ Sk=%8:d Sc=%9:d F=%10:d E=%11:d)';
  ksDefAfterEndFmt = '';
  {<< Default Format strings for output. They can be changed in cCHXTWConsole
    properties. Available arguments are (or any Format variations):
      - `%0:s` = Newline + Current indent
      - `%1:s` = Additional indent
      - `%2:s` = Test Group / Case Name
      - `%3:d` = Nested test depth
      - `%4:d` = Current total assertions evaluated
      - `%5:d` = Current total test cases evaluated
      - `%6:d` = Total owned test cases
      - `%7:d` = Total owned subtests groups
      - `%8:d` = Test cases skipped
      - `%9:d` = Test cases successful
      - `%10:d` = Test cases failed
      - `%11:d` = Other error test cases
      - `%12:d` = Time elapsed
      - `%13:s` = Result of Test / Case as a string
      - `%14:s` = Failed assertion
      - `%15:s` = Fail / Error message
      - `%16:s` = Fail / Error BackTrace
      - `%17:s` = Current time. '' if `ShowTime = @False`.
  }

  ksDefStart = 'Start';
  ksDefSkip = '⚠️ Skipped';
  ksDefSkipGroup = '⛔ Skipped';
  ksDefSuccess = '✅ Success';
  ksDefFail = '❌ Failed';
  ksDefError = '☢️ ¡ERROR!';
  {<< Default test / case result strings. `ksDefSkipGroup` is used in the
    final totals for skipped groups. }

type

{
  cCHXTWConsole
}

  cCHXTWConsole = class(cCHXTestWriter)
  {< Writer that renders the run to human readable console output.

    Every line is produced from one of the `*Fmt` properties with `Format`, so
    the layout can be changed without touching the class. The default format
    strings are the `ksDef*Fmt` constants.

    ```pascal
    Console := cCHXTWConsole(MainTest.AddWriter(cCHXTWConsole));
    Console.ShowInfo := True;
    Console.ShowProgress := True;
    ```

    The totals line is printed in `OnAfterEnd` and the collected failures and
    errors in `WriteSummary`, so the summary goes below the totals.

    @seealso(ucCHXTestWriter)
  }
  protected
    FProgressShown : Boolean;
    //< `True` while a transient progress line is on screen.
    FProgressLen : Integer;
    //< Length of the last progress line, used to erase it.
    FCaseStartLine : String;
    //< Case line kept to redraw it after progress output.
    FLastProgressTick : QWord;
    //< Tick of the last progress redraw, for `ProgressIntervalMS`.

    function CharSize(const aText : String; const aPos : Integer) : Integer;
    //< Byte length of the UTF-8 sequence that starts at `aPos`.
    function CharWidth(const aText : String; const aPos : Integer) : Integer;
    {< Display columns of the UTF-8 sequence that starts at `aPos`.

      One column per code point, except combining marks and variation
      selectors. Control characters count as zero and a tab as one.
    }
    function Columns(const aText : String) : Integer;
    //< Display columns of `aText`.
    function AvailableWidth(const aPrefix : String) : Integer;
    {< Columns left after `aPrefix`; 0 disables wrapping.

      `TextWidth <= 0` also disables wrapping. When the prefix is wider than
      `TextWidth` the result is 0 instead of a useless one-column line.
    }
    procedure SplitSourceLines(const aText : String; const aLines : TStrings);
    //< Split `aText` on CR, LF and CRLF, keeping empty lines.
    procedure WrapLine(const aLine : String; const aFirstWidth,
      aNextWidth : Integer; const aSegments : TStrings);
    {< Split one source line into segments of at most the given widths.

      `aFirstWidth` applies to the first segment and `aNextWidth` to the rest.
      A width `<= 0` disables wrapping for that segment. Breaks prefer spaces;
      a word wider than the available columns is split between code points.
    }
    function WrapText(const aText : String; const aFirstWidth,
      aNextWidth : Integer; const aFirstPrefix,
      aNextPrefix : String) : String;
    {< Wrap `aText` and prefix every resulting line.

      The first line gets `aFirstPrefix` and the rest `aNextPrefix`; existing
      line breaks are preserved. Widths exclude the corresponding prefix.
      An empty text returns an empty string.
    }

    function ResultStr(const ResultType : tCHXTestResultType) : String;
    //< Symbol and text for a result, from the `*Str` properties.
    function FormatStr(const aString : String;
      const TestResults : tCHXTestResults) : String;
    {< Expand a format string with the fields of `TestResults`.

      @param(aString Format string, usually one of the `*Fmt` properties.)
      @param(TestResults Data used as positional arguments.)
      @returns(The formatted text, or an empty string when `aString` is
        empty.)
    }
    procedure WriteStr(const aString : String;
      const TestResults : tCHXTestResults);
    //< Format and write a string without a line break.
    procedure WriteInfo(const TestResults : tCHXTestResults);
    //< Write `TestResults.Info` indented below the case line.
    procedure WriteSummaryItem(const Caption, Text : String);
    //< Write one `Caption: Text` line of the final summary, if not empty.

  public
    TextWidth : Integer;
    {< Maximum output width in columns.

      Messages, assertions, backtraces, information and summary items are
      wrapped to this width. `<= 0` disables wrapping.
    }

    ProgressIntervalMS : Integer;
    {< Minimum milliseconds between progress redraws.

      `<= 0` redraws on every `SendProgress` call; the default of 250 ms keeps
      fast loops from flickering. Progress is always redrawn at the start of a
      case and erased at its end.
    }

    ShowTime : Boolean;
    //< Show actual time where a test started.

    ShowInfo : Boolean;
    //< Render the persistent information sent by cases.

    ShowProgress : Boolean;
    //< Render transient progress using carriage returns.

    IndentStr : String;
    //< Padding added for each nesting level.

    BeforeStartFmt : String;
    //< Format printed once before the run starts.
    AfterEndFmt : String;
    //< Format printed once after the run ends.
    GroupStartFmt : String;
    //< Format of a group start line.
    GroupEndFmt : String;
    //< Format of a group end line.
    CaseStartFmt : String;
    //< Format of a case start line.
    CaseEndFmt : String;
    //< Format of a case end line.
    CaseFailMsgFmt : String;
    //< Format of the failure text; printed for failed and errored cases.
    CaseBackTraceMsgFmt : String;
    //< Format of the backtrace line; printed for failed cases only.

    StartStr : String;
    //< Text for `rtStart`.
    SkipStr : String;
    //< Text for skipped cases.
    SkipGroupStr : String;
    //< String for skipped groups in the final totals.
    SuccessStr : String;
    //< Text for successful results.
    FailStr : String;
    //< Text for failed results.
    ErrorStr : String;
    //< Text for errored results.

    constructor Create; override;
    {< Create the writer with the default formats, symbols and flags. }

    destructor Destroy; override;

    procedure OnBeforeStart; override;
    //< Print `BeforeStartFmt` with an empty result.
    procedure OnGroupStart(const TestResults : tCHXTestResults); override;
    //< Print the group start line.
    procedure OnCaseStart(const TestResults : tCHXTestResults); override;
    {< Print the case start line and reset the progress state.

      The line is kept so it can be redrawn after progress output.
    }
    procedure OnCaseEnd(const TestResults : tCHXTestResults); override;
    {< Erase any progress line, print the case end line and its details.

      Failure details are printed for failed and errored cases; the backtrace
      only for failed ones, because the useful line is lost for an error.
      `Info` is printed when `ShowInfo` is enabled.
    }
    procedure OnCaseProgress(const TestResults : tCHXTestResults;
      const Text : String; const Percent : Integer); override;
    {< Redraw the progress line when `ShowProgress` is enabled.

      `Percent` is shown as `Text (N%)` when it is 0..100, and as plain `Text`
      when it is -1.
    }
    procedure OnGroupEnd(const TestResults : tCHXTestResults); override;
    //< Print the group end line.
    procedure OnAfterEnd(const TestResults : tCHXTestResults); override;
    //< Print the totals block; the summary follows it.
    procedure WriteSummary; override;
    {< Print the collected failures and errors with assertion, message, info
      and backtrace. Nothing is printed when there are no failures.
    }
  end;


implementation

{
  cCHXTWConsole
}

function cCHXTWConsole.CharSize(const aText : String;
  const aPos : Integer) : Integer;
var
  aByte : Byte;
  i : Integer;
begin
  if (aPos < 1) or (aPos > Length(aText)) then Exit(1);

  aByte := Byte(aText[aPos]);
  if aByte < $80 then
    Result := 1
  else if (aByte and $E0) = $C0 then
    Result := 2
  else if (aByte and $F0) = $E0 then
    Result := 3
  else if (aByte and $F8) = $F0 then
    Result := 4
  else
    Result := 1;

  if aPos + Result - 1 > Length(aText) then
    Exit(1);

  for i := 1 to Result - 1 do
    if (Byte(aText[aPos + i]) and $C0) <> $80 then
      Exit(1);
end;

function cCHXTWConsole.CharWidth(const aText : String;
  const aPos : Integer) : Integer;
var
  aSize, i : Integer;
  aCode : Cardinal;
begin
  if (aPos < 1) or (aPos > Length(aText)) then Exit(0);

  aSize := CharSize(aText, aPos);
  aCode := Byte(aText[aPos]);
  if aSize > 1 then
  begin
    aCode := aCode and ((1 shl (7 - aSize)) - 1);
    for i := 1 to aSize - 1 do
      aCode := (aCode shl 6) or (Byte(aText[aPos + i]) and $3F);
  end;

  if (aSize = 1) and (aCode < 32) and (aCode <> 9) then
    Exit(0);

  if ((aCode >= $0300) and (aCode <= $036F)) or
    ((aCode >= $1AB0) and (aCode <= $1AFF)) or
    ((aCode >= $1DC0) and (aCode <= $1DFF)) or
    ((aCode >= $20D0) and (aCode <= $20FF)) or
    ((aCode >= $FE00) and (aCode <= $FE0F)) or
    ((aCode >= $FE20) and (aCode <= $FE2F)) or
    (aCode = $200B) or (aCode = $200D) or (aCode = $2060) then
    Exit(0);

  Result := 1;
end;

function cCHXTWConsole.Columns(const aText : String) : Integer;
var
  aPos, aSize : Integer;
begin
  Result := 0;
  aPos := 1;
  while aPos <= Length(aText) do
  begin
    Inc(Result, CharWidth(aText, aPos));
    aSize := CharSize(aText, aPos);
    Inc(aPos, aSize);
  end;
end;

function cCHXTWConsole.AvailableWidth(const aPrefix : String) : Integer;
begin
  if TextWidth <= 0 then Exit(0);

  Result := TextWidth - Columns(aPrefix);
  if Result < 1 then
    Result := 0;
end;

procedure cCHXTWConsole.SplitSourceLines(const aText : String;
  const aLines : TStrings);
var
  i, aStart : Integer;
begin
  aStart := 1;
  i := 1;
  while i <= Length(aText) do
  begin
    if (aText[i] = #13) or (aText[i] = #10) then
    begin
      aLines.Add(Copy(aText, aStart, i - aStart));
      if (aText[i] = #13) and (i < Length(aText))
        and (aText[i + 1] = #10) then
        Inc(i);
      aStart := i + 1;
    end;
    Inc(i);
  end;

  aLines.Add(Copy(aText, aStart, Length(aText) - aStart + 1));
end;

procedure cCHXTWConsole.WrapLine(const aLine : String;
  const aFirstWidth, aNextWidth : Integer; const aSegments : TStrings);
var
  aPos, aStart, aLastSpace, aCol, aAvail : Integer;
  aSize, aWidth, j, k : Integer;
  aChar : String;
begin
  if (aFirstWidth <= 0) and (aNextWidth <= 0) then
  begin
    aSegments.Add(aLine);
    Exit;
  end;

  aPos := 1;
  aStart := 1;
  aLastSpace := 0;
  aCol := 0;
  aAvail := aFirstWidth;

  while aPos <= Length(aLine) do
  begin
    aSize := CharSize(aLine, aPos);
    aChar := Copy(aLine, aPos, aSize);
    aWidth := CharWidth(aLine, aPos);

    if (aChar = ' ') or (aChar = #9) then
      aLastSpace := aPos;

    if (aAvail > 0) and (aCol + aWidth > aAvail)
      and (aPos > aStart) then
    begin
      if aLastSpace >= aStart then
      begin
        // Break at the last space and drop it from the output.
        aSegments.Add(TrimRight(
          Copy(aLine, aStart, aLastSpace - aStart)));
        aStart := aLastSpace + 1;
        while (aStart <= Length(aLine))
          and ((aLine[aStart] = ' ') or (aLine[aStart] = #9)) do
          Inc(aStart);

        // Recalculate the column of the new line, including the current
        // character unless it was the space used for the break.
        aCol := 0;
        j := aStart;
        while j < aPos do
        begin
          k := CharSize(aLine, j);
          Inc(aCol, CharWidth(aLine, j));
          Inc(j, k);
        end;
        if aPos >= aStart then
          Inc(aCol, aWidth);

        aAvail := aNextWidth;
        aLastSpace := 0;
        Inc(aPos, aSize);
        Continue;
      end;

      // No space to break at: split between code points.
      aSegments.Add(Copy(aLine, aStart, aPos - aStart));
      aStart := aPos;
      aCol := aWidth;
      aAvail := aNextWidth;
      aLastSpace := 0;
      Inc(aPos, aSize);
      Continue;
    end;

    Inc(aCol, aWidth);
    Inc(aPos, aSize);
  end;

  if aStart <= Length(aLine) then
    aSegments.Add(Copy(aLine, aStart, Length(aLine) - aStart + 1))
  else if aSegments.Count = 0 then
    aSegments.Add('');
end;

function cCHXTWConsole.WrapText(const aText : String;
  const aFirstWidth, aNextWidth : Integer;
  const aFirstPrefix, aNextPrefix : String) : String;
var
  aSource, aSegments : TStringList;
  i, j : Integer;
  aPrefix : String;
  aFirstLine, aFirstOutput : Boolean;
begin
  if aText = '' then Exit('');

  aSource := TStringList.Create;
  aSegments := TStringList.Create;
  try
    SplitSourceLines(aText, aSource);

    Result := '';
    aFirstLine := True;
    aFirstOutput := True;
    for i := 0 to aSource.Count - 1 do
    begin
      aSegments.Clear;
      if aFirstLine then
        WrapLine(aSource[i], aFirstWidth, aNextWidth, aSegments)
      else
        WrapLine(aSource[i], aNextWidth, aNextWidth, aSegments);

      for j := 0 to aSegments.Count - 1 do
      begin
        if aFirstLine then
          aPrefix := aFirstPrefix
        else
          aPrefix := aNextPrefix;

        if not aFirstOutput then
          Result := Result + LineEnding;
        Result := Result + aPrefix + aSegments[j];
        aFirstLine := False;
        aFirstOutput := False;
      end;
    end;
  finally
    aSegments.Free;
    aSource.Free;
  end;
end;

function cCHXTWConsole.ResultStr(const ResultType : tCHXTestResultType) : String;
begin
  case ResultType of
    rtStart : Result := StartStr;
    rtSkip : Result := SkipStr;
    rtSuccess : Result := SuccessStr;
    rtFailed : Result := FailStr;
    rtError : Result := ErrorStr;
  otherwise // rtNone
    Result := '';
  end;
end;

function cCHXTWConsole.FormatStr(const aString : String;
  const TestResults : tCHXTestResults) : String;
var
  LineIndent, TimeStr, MsgIndent : String;
  MsgWidth : Integer;
begin
  if ShowTime then
    TimeStr := TimeToStr(Time)
  else
    TimeStr := '';

  LineIndent := DupeString(IndentStr, TestResults.TreeDepth);
  MsgIndent := LineIndent + IndentStr + IndentStr;
  MsgWidth := AvailableWidth(MsgIndent);

  Result := Format(aString,
    [
      LineEnding + LineIndent,          // `%0:s` = Newline + Current indent
      IndentStr,                        // `%1:s` = Additional indent
      TestResults.TestName,              // `%2:s` = Test Group / Case Name
      TestResults.TreeDepth,             // `%3:d` = Nested test depth
      TestResults.NAsserts,              // `%4:d` = Current total assertions
      TestResults.NCases,                // `%5:d` = Current total test cases
      TestResults.NOwnedCases,           // `%6:d` = Total owned test cases
      TestResults.NSubGroups,            // `%7:d` = Total owned tests groups
      TestResults.NSkip,                 // `%8:d` = Test cases skipped
      TestResults.NSuccess,              // `%9:d` = Test cases successful
      TestResults.NFailed,               // `%10:d` = Test cases failed
      TestResults.NError,                // `%11:d` = Other error test cases
      TestResults.TimeElapsed,           // `%12:d` = Time elapsed
      ResultStr(TestResults.ResultType), // `%13:s` = Result of Test / Case
      WrapText(TestResults.FailedAssert, // `%14:s` = Failed assertion
        MsgWidth, MsgWidth, '', MsgIndent),
      WrapText(TestResults.Message,      // `%15:s` = Fail / Error message
        MsgWidth, MsgWidth, '', MsgIndent),
      WrapText(TestResults.BackTrace,    // `%16:s` = Fail / Error BackTrace
        MsgWidth, MsgWidth, '', MsgIndent),
      TimeStr                           // `%17:s` = Current time
    ]);
end;

procedure cCHXTWConsole.WriteStr(const aString : String;
  const TestResults : tCHXTestResults);
var
  aStr : String;
begin
  aStr := FormatStr(aString, TestResults);
  if aStr <> '' then
    Write(aStr);
end;

procedure cCHXTWConsole.WriteInfo(const TestResults : tCHXTestResults);
var
  LineIndent, aInfo : String;
  aWidth : Integer;
begin
  if TestResults.Info = '' then Exit;

  LineIndent := DupeString(IndentStr, TestResults.TreeDepth + 2);
  aWidth := AvailableWidth(LineIndent);
  aInfo := WrapText(TestResults.Info, aWidth, aWidth,
    LineIndent, LineIndent);
  Write(LineEnding + aInfo);
end;

procedure cCHXTWConsole.WriteSummaryItem(const Caption, Text : String);
var
  FirstPrefix, NextPrefix, aText : String;
  aWidth : Integer;
begin
  if Text = '' then Exit;

  FirstPrefix := IndentStr + IndentStr + Caption + ': ';
  NextPrefix := DupeString(' ', Columns(FirstPrefix));
  aWidth := AvailableWidth(FirstPrefix);
  aText := WrapText(Text, aWidth, aWidth, FirstPrefix, NextPrefix);
  WriteLn(aText);
end;

constructor cCHXTWConsole.Create;
begin
  inherited Create;

  IndentStr := ksDefIndent;
  BeforeStartFmt := ksDefBeforeStartFmt;
  AfterEndFmt := ksDefAfterEndFmt;
  GroupStartFmt := ksDefGroupStartFmt;
  GroupEndFmt := ksDefGroupEndFmt;
  CaseStartFmt := ksDefCaseStartFmt;
  CaseEndFmt := ksDefCaseEndFmt;
  CaseFailMsgFmt := ksDefFailMsgFmt;
  CaseBackTraceMsgFmt := ksDefBckTrcMsgFmt;
  StartStr := ksDefStart;
  SkipStr := ksDefSkip;
  SkipGroupStr := ksDefSkipGroup;
  SuccessStr := ksDefSuccess;
  FailStr := ksDefFail;
  ErrorStr := ksDefError;

  TextWidth := 80;
  ProgressIntervalMS := kDefProgInterval;
  ShowTime := True;
  ShowInfo := False;
  ShowProgress := False;
  FProgressShown := False;
  FProgressLen := 0;
  FCaseStartLine := '';
  FLastProgressTick := 0;
end;

destructor cCHXTWConsole.Destroy;
begin
  inherited Destroy;
end;

procedure cCHXTWConsole.OnBeforeStart;
var
  TREmpty : tCHXTestResults;
begin
  TREmpty.Init;
  TREmpty.ResultType := rtStart;
  TREmpty.TreeDepth := 0;
  WriteStr(BeforeStartFmt, TREmpty);
end;

procedure cCHXTWConsole.OnGroupStart(const TestResults : tCHXTestResults);
begin
  WriteStr(GroupStartFmt, TestResults);
end;

procedure cCHXTWConsole.OnCaseStart(const TestResults : tCHXTestResults);
var
  aLine : String;
begin
  aLine := FormatStr(CaseStartFmt, TestResults);
  FCaseStartLine := aLine;
  if Copy(FCaseStartLine, 1, Length(LineEnding)) = LineEnding then
    Delete(FCaseStartLine, 1, Length(LineEnding));

  FProgressShown := False;
  FProgressLen := 0;
  FLastProgressTick := 0;

  if aLine <> '' then
    Write(aLine);
end;

procedure cCHXTWConsole.OnCaseEnd(const TestResults : tCHXTestResults);
begin
  if FProgressShown then
  begin
    Write(#13, DupeString(' ', FProgressLen), #13);
    if FCaseStartLine <> '' then
      Write(FCaseStartLine);
    FProgressShown := False;
    FProgressLen := 0;
    FLastProgressTick := 0;
  end;

  WriteStr(CaseEndFmt, TestResults);
  if (TestResults.ResultType in [rtFailed, rtError]) then
  begin
    WriteStr(CaseFailMsgFmt, TestResults);
    // Until a solution is found for Error backtrace...
    if (TestResults.ResultType in [rtFailed]) then
      WriteStr(CaseBackTraceMsgFmt, TestResults);
  end;

  if ShowInfo then
    WriteInfo(TestResults);
end;

procedure cCHXTWConsole.OnCaseProgress(const TestResults : tCHXTestResults;
  const Text : String; const Percent : Integer);
var
  aLine, LineIndent : String;
  aTick : QWord;
begin
  if not ShowProgress then Exit;

  if (ProgressIntervalMS > 0) then
  begin
    aTick := GetTickCount64;
    if (FProgressShown)
    and (aTick - FLastProgressTick < QWord(ProgressIntervalMS)) then
      Exit;
    FLastProgressTick := aTick;
  end;

  LineIndent := DupeString(IndentStr, TestResults.TreeDepth + 2);
  if Percent >= 0 then
    aLine := Format('%s%s (%d%%)', [LineIndent, Text, Percent])
  else
    aLine := LineIndent + Text;

  Write(#13, DupeString(' ', FProgressLen), #13, aLine);
  FProgressLen := Length(aLine);
  FProgressShown := True;
end;

procedure cCHXTWConsole.OnGroupEnd(const TestResults : tCHXTestResults);
begin
  WriteStr(GroupEndFmt, TestResults);
end;

procedure cCHXTWConsole.OnAfterEnd(const TestResults : tCHXTestResults);
var
  Time : Double;
begin
  // Totals are printed before the collected failure summary.

  // Converting MS to TTimeDate
  Time := TestResults.TimeElapsed / MSecsPerDay;

  WriteLn;
  WriteLn;
  WriteLn('Totals:');
  WriteLn(IndentStr, Format('Time: %s / Asserts: %d / Cases: %d / Groups: %d',
    [TimeToStr(Time), TestResults.NAsserts, TestResults.NCases,
    TestResults.NSubGroups]));
  WriteLn('Results:');
  WriteLn(IndentStr, Format(
    '%s: %d / %s (G): %d / %s (C): %d / %s: %d / %s: %d',
    [SuccessStr, TestResults.NSuccess,
    SkipGroupStr, TestResults.NSkippedGroups,
    SkipStr, TestResults.NSkip,
    FailStr, TestResults.NFailed,
    ErrorStr, TestResults.NError]));
  WriteLn;
end;

procedure cCHXTWConsole.WriteSummary;
var
  i : Integer;
  aFailure : tCHXTestFailure;
  aName : String;
begin
  if Failures.Count = 0 then Exit;

  WriteLn('Failures and errors:');
  for i := 0 to Failures.Count - 1 do
  begin
    aFailure := Failures[i];

    if aFailure.TestPath <> '' then
      aName := aFailure.TestPath + '.' + aFailure.CaseName
    else
      aName := aFailure.CaseName;

    WriteLn(IndentStr, ResultStr(aFailure.ResultType), ' ', aName);

    WriteSummaryItem('Assertion', aFailure.FailedAssert);
    WriteSummaryItem('Message', aFailure.Message);
    WriteSummaryItem('Info', aFailure.Info);
    WriteSummaryItem('Backtrace', aFailure.BackTrace);
  end;

  WriteLn;
end;

initialization

finalization

end.
