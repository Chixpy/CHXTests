# ChangeLog 2026

## 2026-11-27 02:11

Add no-Sigma SameValue overloads and rename SameValueFunc macro

### `ucCHXTestGroup.inc`
- Rename the `TypeSameValue` macro to `SameValueFunc` in the header, macro
  examples and generated `TestSameValueMethods` code.
- Add `MustEqual`, `MustNotEqual`, `MayEqual` and `MayNotEqual` overloads
  without `Sigma` when `TestSameValueMethods` is active. They use
  `SameValueFunc(Value, Correct, Default(CustomType))`, so the configured
  function can apply its default tolerance.

### `ucCHXTestGroup.pas`
- Update the `SameValueFunc` macro defines used when generating the built-in
  `Single` and `Double` assertions.
- Update float assertion PasDoc to describe the `(Value, Correct, Sigma)` and
  `(Value, Correct)` forms.

### `Docs/ucCHXTestGroup.inc.md`
- Document the no-Sigma `SameValueFunc` overloads and the
  `TypeSameValue` -> `SameValueFunc` macro rename.
- Document the `Sigma = 0` or `Default(...)` contract for default tolerance.
- Move the generated-method include in the custom-type example to a `public`
  section so assertions are not discovered as test cases.

### `Docs/ucCHXTestGroup.md`
- Document the optional `Sigma` for `Single`/`Double` `SameValue` assertions,
  including the default-tolerance contract and a no-Sigma example.

## 2026-11-22 20:52

Replace Generics.Collections with fgl

### `ucCHXTestGroup.pas`
- Use `fgl`: `TFPGList` for test cases and `TFPGObjectList` for child groups
  and writers.
- Replace `AddRange` with `AddList`, `Contains` with `IndexOf` and
  `OwnsObjects` with `FreeObjects`.
- Add `=` and `<>` operators to `tTestCase` so the generic list can compare
  records; equality uses name, enabled flag and bound method.

### `ucCHXTestWriter.pas`
- Use `TFPGList` for `Failures` and `TFPGObjectList` for the writer list.
- Add `=` and `<>` operators to `tCHXTestFailure` for the generic list.

### `ucCHXTWJSON.pas`
- Use `fgl` for the case list, group list and group stack.

### Verification
- All 11 examples rebuild and exit 0 with `0 unfreed memory blocks`.
- `SelfTest` reports 16 cases and 233 assertions; `JSONTest` validates the
  document.

## 2026-11-22 20:19

Miscellaneous changes and documentation updates

### `utCHXTestResults.pas`, `ucCHXTestGroup.pas`
- Renamed `NSubTests` to `NSubGroups` in the results record and its uses.
- Stop recording the backtrace for unexpected exceptions: it only points to
  `RunCase` and the useful line is lost after the unwind.

### `ucCHXTWConsole.pas`
- Print the backtrace only for failed cases; errors only print the message.
- Documented the 250 ms default `ProgressIntervalMS` and the new format
  argument name.

### `ucCHXTestWriter.pas`
- Documented that both `AddWriter` overloads propagate writers to every
  descendant, and that `BackTrace` is empty for errored cases.

### `Examples/fpcfg.cfg`
- Made `-gh` conditional: define `RELEASE` to build without heap tracing.

### `Examples/SelfTest.pas`
- Updated the result field and progress interval checks after the renames and
  the new default.

### Documentation
- Synced `README.md` and `Docs/*.md` with the renamed callbacks and result
  field, the writer propagation, the 250 ms progress default, the `RELEASE`
  build and the missing error backtrace.

## 2026-11-22 16:11

Little custom fixes.

- `cCHXTWConsole`: Setting 250ms as default progress update interval.
- `Examples/ProgressTest.pas`: Using default progress update interval instead
  of force drawing al iterations.
- `cCHXTestGroup`, `cCHXTestWriter` and descendants: Renaming some methods to
  be more clear.
- `cCHXTestWrites`: `OnCaseProgress` set default `Percentage` parameter to -1.

## 2026-11-21 20:36

Wrap console text and throttle progress redraws.

### `ucCHXTWConsole.pas`
- Use `TextWidth` to wrap failed assertions, messages, backtraces, case
  information and summary items while preserving the indentation.
- Add a minimal UTF-8 decoder so widths count code points and lines never
  split inside a multibyte sequence.
- Break at spaces when possible; split long words between code points.
- Keep summary continuations aligned under the caption text.
- Add `ProgressIntervalMS` (default 100 ms) to throttle progress redraws;
  `<= 0` redraws on every call.

### `Examples/SelfTest.pas`
- Add `CheckConsoleWrap`: defaults, UTF-8 columns, prefixes, existing line
  breaks, repeated spaces, long words and disabled wrapping.
- Self-test now runs 16 cases and 233 assertions.

### `Examples/ProgressTest.pas`
- Show a long `Info` text that wraps, and set `ProgressIntervalMS := 0` so the
  instantaneous loop still displays every step.

### `Docs/ucCHXTWConsole.md`
- Document `TextWidth`, `ProgressIntervalMS`, the wrapping rules and the
  progress throttle.

### `Docs/Examples.md`
- Update `ProgressTest` and `SelfTest` descriptions and counts.

### `README.md`
- Document wrapping and progress throttling, and remove both pending ideas.

## 2026-11-18 20:22

Document the library and its units in their current state.

### `Docs/`
- Add `index.md`: purpose, unit map, requirements, build and exit codes.
- Add `utCHXTestResults.md`: result enum, counters and aggregation.
- Add `ucCHXTestGroup.md`: cases, tree building, running, assertions,
  info/progress, registration and caveats.
- Add `ucCHXTestGroup.inc.md`: generated assertions, defines and pitfalls.
- Add `ucCHXTestWriter.md`: event model, paths, failures and a minimal writer.
- Add `ucCHXTWConsole.md`: output, format arguments and result strings.
- Add `ucCHXTWJSON.md`: document schema and guarantees.
- Add `Examples.md`: purpose and expected results of every example program.

### `README.md`
- Link the new `Docs` reference from the introduction.

### `utCHXTestResults.pas`
- Document the unit, the result enum (order and aggregation), every record
  field, `Init` and `AddResult`.

### `ucCHXTestWriter.pas`
- Document the unit, `cCHXTestWriter`, `CurrentPath`, `AddFailure`, every
  `On*` hook, `WriteSummary` and the failure types.

### `ucCHXTestGroup.pas`
- Document the unit, `tTestCase`, the class, cases, child groups and writers.
- Document `Create`, `Destroy`, `AddRegistered`, `RunCase`, `RunAllCases`,
  `GetCasePos`, `SetCaseEnabled`, `SendInfo` and `SendProgress`.
- Document the `Do*` hooks, the `Notify*` helpers and the `AddCase*` methods.
- Document `RegisterCHXTestGroup` and the generated comparison assertions.
- Clarify writer ownership/propagation and the `AddWriter` overloads.

### `ucCHXTWConsole.pas`
- Document the class, properties, format strings, result strings and hooks.

### `ucCHXTWJSON.pas`
- Document the class, the internal document nodes, the hooks and the
  serialization rules.

## 2026-11-18 16:23

Add the JSON writer for automated checks.

### `ucCHXTestWriter.pas`
- Move `CurrentPath` from `private` to `protected` so writers can label groups
  and cases with the full path.

### `ucCHXTWJSON.pas`
- Add `cCHXTWJSON`, a dependency-free JSON writer with a nested group tree,
  paths, counts, durations, case details and document metadata.
- Generate the document when the observed root group ends; this also supports
  writers attached only to a child.
- Save automatically through `FileName`, expose `Lines` and `SaveError`, and
  ignore progress and console output.

### `Examples/JSONTest.pas`
- Add a demo that writes `bin/JSONTest.json`, validates it with `fpjson` and
  exits with `0` when the document matches.

### `Examples/SelfTest.pas`
- Add `CheckJSONWriter` plus an escaping target; SelfTest now runs 15 cases
  with 218 assertions.

### `Examples/*.pas`
- Add the optional JSON writer to `BasicTest`, `ExceptionTest`,
  `SimplestTest`, `SoftTest`, `SubTests`, `Subsubtest`, `WriterAfterChild`
  and `WriterInChild`; their first argument is the output file.
- Attach the JSON writer to the child group in `WriterInChild`.
- Leave `ProgressTest`, `JSONTest` and `SelfTest` unchanged.

### Documentation
- README: document the JSON writer, its schema and limitations.
- README/AGENTS: document the optional JSON output argument of the examples.
- ToDo/AGENTS: remove the JSON item and refresh the layout and SelfTest
  counts.

## 2026-11-18 01:37

Document runner semantics and remove stale TODOs.

### `README.md`
- Reorganize the examples and usage sections.
- Document test semantics: published cases, skips, result types and exit codes.
- Document hard/soft assertions, exception assertions and custom types.
- Document persistent info, transient progress and the console opt-in switches.
- Document writer ownership, collected failures, `ShowSummary`, `WriteSummary`
  and the console results line.
- Move the remaining unimplemented assertions and writer ideas to a pending
  ideas section instead of inline TODOs.

### `ucCHXTWConsole.pas`
- Remove the stale TODO comments now that the final failure report exists.

### `ucCHXTestGroup.pas`
- Clarify that duplicate child names are ignored and that a future
  `stIgnored` state could report them.
- Mark regular-expression case selection as a future feature.

### Verification
- Rebuild and run all ten examples; each exits with `0` and reports
  `0 unfreed memory blocks`.
- Compile and run the README example; it exits with `1` by design because of
  the intentional `MustTrue(False)`.
- `SelfTest` runs 14 cases with 181 assertions.

## 2026-11-18 01:18

Add failure summaries and refresh the commit workflow.

### `ucCHXTestWriter.pas`
- Add `tCHXTestFailure` and `tCHXTestFailureList`.
- Add non-virtual `Process*` event methods that maintain the group path stack
  and collect failed/errored cases before calling the virtual hooks.
- Expose the collected cases through `Failures`.
- Add `ShowSummary` (enabled by default) and the virtual `WriteSummary`.
- Include assertion, message, backtrace and case info in each failure.

### `ucCHXTestGroup.pas`
- Notify writers through the new `Process*` methods instead of the virtual
  hooks directly.

### `ucCHXTWConsole.pas`
- Render the collected failures and errors after the totals.
- Indent multiline summary values.
- Add `SkipGroupStr` for groups skipped in the final line.
- Merge skipped groups into the results line and remove the separate
  `Groups skipped` line.
- Use `⛔ Skipped` for groups, keep `⚠️ Skipped` for cases, and use
  `☢️ ¡ERROR!` for errors.

### `Examples/SelfTest.pas`
- Check failure collection, path construction, summary dispatch and case info.
- Add a summary recorder test for `ShowSummary`.

### `Examples/BasicTest.pas`
- Add a disabled case and update the expected results to include one skip.
- Fix the progress percentage calculation in the intentional error case.

### Workflow
- Update `git_commit.sh` to generate its own `LastChanges.md` template,
  require the file to be ignored and support `--add-ignore`.
- Remove `LastChanges.example.md`.
- Ignore `objcompleted.sh` and `Completed/`.

### Verification
- Rebuild and run all ten examples; each exits with `0` and reports
  `0 unfreed memory blocks`.
- `SelfTest` passes with 14 cases and 181 assertions.
- Check the merged results line and the final failure summary in `BasicTest`,
  `ExceptionTest` and `SoftTest`.

## 2026-11-16 17:49

Add case info and progress reporting.

### `utCHXTestResults.pas`
- Add `Info` for persistent case information and reset it in `Init`.

### `ucCHXTestWriter.pas`
- Add virtual `OnCaseInfo` and `OnCaseProgress` callbacks, both no-op by
  default.

### `ucCHXTestGroup.pas`
- Add `SendInfo`, which appends text to the current case result and notifies
  writers.
- Add `SendProgress` for transient progress with an optional percentage.
- Track the current case so callbacks receive its result; calls outside a case
  fall back to the group result.

### `ucCHXTWConsole.pas`
- Add opt-in `ShowInfo` and `ShowProgress` switches, disabled by default.
- Print persistent info at case end with indentation.
- Render progress with `\r`, clear previous updates and restore the case line
  before printing the result.
- Split format application from writing so the case line can be restored.

### `Examples/ProgressTest.pas`
- Add an example with a configurable progress loop and persistent info.
- Accept an optional iteration count (default 10) and self-check the results
  and stored info.

### `README.md`
- Document info/progress and the new example.

### Verification
- Rebuild and run all ten examples; each exits with `0` and reports
  `0 unfreed memory blocks`.
- Check `ProgressTest` with default, custom, invalid and non-positive
  iteration counts.

## 2026-11-16 16:42

Add soft assertions and unify the assertion include.

### `ucCHXTestGroup.pas`
- Add `MayTrue`, `MayFalse` and the internal `MayFail` helper.
- Add soft `MayRaise`/`MayNotRaise` with `TProcedure` and `tTestMethod`
  overloads, preserving inner `eCHXTestFailed` re-raising.
- Store soft failures per case, clear them at case start and combine them with
  hard failures or unexpected errors.
- Report cases with only soft failures as `rtFailed` with a `Soft failures (N)`
  message.
- Add resource strings for soft-failure messages.

### `ucCHXTestGroup.inc`
- Generate `May*` methods alongside `Must*` from the single public include.
- Keep full parity for equality, `SameValue`, ordering and custom types.
- Remove the separate `ucCHXTestGroupMay.inc`; custom types need only one
  include per declaration/implementation.

### `Examples/SoftTest.pas`
- Add an example covering soft failures, a later hard failure and a later
  successful `Must`, with self-checked expected results.

### `Examples/SelfTest.pas`
- Add pass/fail target groups for `MayRaise`/`MayNotRaise`.
- Check soft messages, assertion counts and inner hard-failure re-raising.

### `README.md`
- Document soft assertions and exception assertions.
- Remove the completed TODOs.

## 2026-11-16 15:26

Add exception assertions and extend the self-tests.

### Test runner (`ucCHXTestGroup.pas`)
- Add `MustRaise` and `MustNotRaise` overloads for `TProcedure` and
  `tTestMethod` (`procedure of object`).
- Accept the expected exception class and its subclasses. `nil` means
  `Exception`, because FPC does not accept a class reference as a default
  parameter value.
- Preserve the original exception address for the backtrace and include the
  expected class, actual class and exception message in failure messages.
- Re-raise an internal `eCHXTestFailed` unless it is the expected class, so an
  assertion failure inside the procedure is not hidden.
- Add resource strings for the new failure messages.

### Examples
- Add `ExceptionTest.pas` with three outcomes: the expected exception, no
  exception and a different exception. It returns `0` when the intentional
  result (one success and two failures) is produced.
- Extend `SelfTest.pas` with `MustRaise`/`MustNotRaise` coverage, including
  method references, subclasses, failure messages and inner assertion
  re-raising.

### Verification
- Rebuild and run all eight examples; all exit with `0` and report
  `0 unfreed memory blocks`.
- `SelfTest` now runs 11 successful cases with 118 assertions.
- `ExceptionTest` reports the expected 1 success and 2 failures.
- `BasicTest` still reports 1 success, 1 failure and 1 error.

## 2026-11-16 00:49

Make skip handling and result propagation reliable.

### Test runner (`ucCHXTestGroup.pas`, `utCHXTestResults.pas`)
- Finalize `RunAllCases` through `try..finally`, so start/end notifications
  stay paired and the root finishes normally even when it is disabled.
- Report disabled and empty groups as `rtSkip`; count them in the new
  `NSkippedGroups` field and add a disabled group's own cases to `NSkip`.
- Return the error exit code from `RunCase` when the requested case does not
  exist, instead of leaving the result undefined.
- Map every result through one helper: `0` success, `1` failure, `2` error and
  `3` for skip/not executed.

### Console writer (`ucCHXTWConsole.pas`)
- Show `Groups skipped` in the final totals.

### Examples
- Propagate `RunAllCases` to `ExitCode` in all examples.
- Make `BasicTest` return `0` when it produces its intentional result: one
  success, one failure and one error.
- Add `SelfTest.pas`, which checks counters, result types, skipped cases and
  groups, disabled subtrees and missing cases. It exits with `1` on mismatch.

### Documentation and repository
- Document the exit-code mapping and `SelfTest` in `README.md`.
- Ignore `AGENTS.md`, `RoadMap.md` and local `ToDo.md` in `.gitignore`.

### Verification
- Rebuild and run the six examples plus `SelfTest`; all exit with `0` and
  report `0 unfreed memory blocks`.
- Confirm `BasicTest` keeps 1 success, 1 failure and 1 error.
- Corrupt a temporary `SelfTest` expectation and confirm it exits with `1`.

## 2026-11-14 17:57

Remove the `TestUtils` dependency and make method discovery standalone.

### Test runner

- Replace `TestUtils.GetMethodList` with a local `GetPublishedMethodList`
  helper in `ucCHXTestGroup.pas`.
- Walk the VMT published method table directly and detect at runtime whether
  entries start at offset 4 or 8, covering both packed and aligned FPC
  layouts.
- Keep inherited test cases and let overridden published methods resolve to
  the most derived implementation.
- Remove the now unused `TypInfo` unit from the interface uses.

### Documentation and repository

- Update `README.md`: the FPC RTL is the only dependency, and remove the
  generic CHXPas and SDL3 references.
- Remove the obsolete `Readme.txt` and `Readme.org` files.

### Verification

- Rebuild and run all examples; `BasicTest` still reports 1 success,
  1 failure and 1 error, with no memory leaks.
- Verify with a temporary inheritance test that inherited and overridden
  published methods are discovered correctly.

## 2026-11-14 16:11

Initial standalone CHXTests import

### Repository

- Move all project files from `CHXTests/CHXTests/` to the repository root.
- Add `.gitignore` for build outputs, FPC artifacts and `LastChanges.md`.

### Build

- Update `Examples/fpcfg.cfg` to use local paths (`-Fu..`, `-Fi..`,
  `-FEbin`, `-FUlib`) instead of CHXPas and SDL3 include directories.
- Update `Examples/build.sh` and `Examples/Build.bat` to create local
  `bin` and `lib` directories and stop using `../../tmp/lib`.

### Examples

- Replace obsolete `TestTrue` calls with `MustTrue`.
- Fix the syntax error in `Examples/WriterInChild.pas`.

### Documentation

- Rename `Readme.md` to `README.md`.
- Document requirements, the `TestUtils` dependency and how to build the
  examples as a standalone project.

