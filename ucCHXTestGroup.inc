{%MainUnit ucCHXTestGroup.pas}
(*
  Include file for creating `Must[x]` and `May[x]` assertion methods for
  `cCHXTestGroup` (or any descendant) for types.

  This single include generates both the `Must*` and `May*` methods.

  With this unit next methods can be declared an implemented:
    - `MustEqual`, `MustNotEqual` with `=` and `<>` comparisons
    - `MustEqual`, `MustNotEqual` with a `<SameValueFunc>(Var1, Var2, Sigma)`
      function, and overloads without `Sigma` that use
      `Default(CustomType)`.
    - `MustGreater`, `MustLess`, `MustGrtEqu`, `MustLssEqu` with `<`, `>`,
      `<=` and `>=` comparisons.
    - The corresponding `May*` soft assertions.

  For implementation, a function that converts it to a string is needed (to
    show values on failed asserts).

  For method declaration:

  ```
    <cTestClass> = class(cCHXTestGroup)
      [...]
      {$MACRO ON}

      {$PUSH}
      {$DEFINE TestMethodsDecl}   // Add declarations
      {$UNDEF TestMethodsImpl}    // Don't add implementation

      {$DEFINE TestEquMethods}        // Add `=` and `<>`
      {$DEFINE TestSameValueMethods} // Add <SameValueFunc>
      {$DEFINE TestGrtLssMethods}    // Add `<`, `>`, `<=` and `>=`

      {$DEFINE CustomType := <CustomType>} // Type for assertions
      {$I 'ucCHXTestGroup.inc'}

      {$POP}
      [...]
    end;
  ```

  For method implementation:

  ```
  implementation
  [...]
  {$MACRO ON}

  {$PUSH}
  {$UNDEF TestMethodsDecl}   // Don't add declarations
  {$DEFINE TestMethodsImpl}   // Add implementations
  {$DEFINE TestGroupClass := <cTestClass>}

  // Same defines as in declaration of current type
  {$DEFINE TestEquMethods}     // `=` and `<>`
  {$DEFINE TestSameValueMethods} // <SameValueFunc>
  {$DEFINE SameValueFunc := <SameValueFunc>}
  {$DEFINE TestGrtLssMethods} // `<`, `>`, `<=` and `>=`

  {$DEFINE FToString := <FunctionToString>}
  {$DEFINE CustomType := <CustomType>}
  {$I 'ucCHXTestGroup.inc'}
  {$POP}
  [...]
  ```

  ***NOTE***: Instead do not define a value with `{.$DEFINE`, it's better
  undefine it with `{$UNDEF` before include this file.

  ***NOTE***: Maybe set `ucCHXTestGroup.inc` directory is needed to be added.
*)

// Test group declaration

{$IFDEF TestMethodsDecl}

  {$IFDEF TestEquMethods}

procedure MustEqual(const Value, Correct: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

  {$IFDEF TestSameValueMethods}

procedure MustEqual(const Value, Correct, Sigma: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustNotEqual(const Value, Correct, Sigma : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

  {$IFDEF TestGrtLssMethods}

procedure MustGreater(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustLess(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustGrtEqu(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MustLssEqu(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

{$ENDIF}

// ---- Implementation section

{$IFDEF TestMethodsImpl}

  {$IFDEF TestEquMethods}

procedure TestGroupClass.MustEqual(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value = Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustNotEqual(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value <> Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

  {$IFDEF TestSameValueMethods}

procedure TestGroupClass.MustEqual(const Value, Correct, Sigma: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if SameValueFunc(Value, Correct, Sigma) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustNotEqual(const Value, Correct, Sigma : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if not SameValueFunc(Value, Correct, Sigma) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if SameValueFunc(Value, Correct, Default(CustomType)) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if not SameValueFunc(Value, Correct, Default(CustomType)) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

  {$IFDEF TestGrtLssMethods}

procedure TestGroupClass.MustGreater(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value > Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsGreaterFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustLess(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value < Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsLessFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustGrtEqu(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value >= Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsGrtEquFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MustLssEqu(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value <= Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsLssEquFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MustFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

{$ENDIF}

// ---- Soft assertions

{$IFDEF TestMethodsDecl}

  {$IFDEF TestEquMethods}

procedure MayEqual(const Value, Correct: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

  {$IFDEF TestSameValueMethods}

procedure MayEqual(const Value, Correct, Sigma: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayNotEqual(const Value, Correct, Sigma : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

  {$IFDEF TestGrtLssMethods}

procedure MayGreater(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayLess(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayGrtEqu(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
procedure MayLssEqu(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;

  {$ENDIF}

{$ENDIF}

// ---- Implementation section

{$IFDEF TestMethodsImpl}

  {$IFDEF TestEquMethods}

procedure TestGroupClass.MayEqual(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value = Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayNotEqual(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value <> Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

  {$IFDEF TestSameValueMethods}

procedure TestGroupClass.MayEqual(const Value, Correct, Sigma: CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if SameValueFunc(Value, Correct, Sigma) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayNotEqual(const Value, Correct, Sigma : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if not SameValueFunc(Value, Correct, Sigma) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if SameValueFunc(Value, Correct, Default(CustomType)) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayNotEqual(const Value, Correct : CustomType;
  Sender : String = ''; Msg : String = ''; ErrAdrs: Pointer = nil);
  overload;
begin
  Inc(NCaseAsserts);
  if not SameValueFunc(Value, Correct, Default(CustomType)) then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsNotEqualFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

  {$IFDEF TestGrtLssMethods}

procedure TestGroupClass.MayGreater(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value > Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsGreaterFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayLess(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value < Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsLessFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayGrtEqu(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value >= Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsGrtEquFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

procedure TestGroupClass.MayLssEqu(const Value, Correct : CustomType;
  Sender, Msg : String; ErrAdrs: Pointer);
begin
  Inc(NCaseAsserts);
  if Value <= Correct then Exit; // OK

  if Sender = '' then Sender := {$I %CURRENTROUTINE%};
  if Msg = '' then Msg := rsLssEquFmt;
  if not Assigned(ErrAdrs) then ErrAdrs := CallerAddr;

  MayFail(Sender, Format(Msg, [FToString(Value), FToString(Correct)]), ErrAdrs);
end;

  {$ENDIF}

{$ENDIF}
