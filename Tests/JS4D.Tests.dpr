program JS4D.Tests;

{$APPTYPE CONSOLE}

{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  DUnitX.TestFramework,
  JS4D.Types in '..\Source\Core\JS4D.Types.pas',
  JS4D.ArrayObject in '..\Source\Core\JS4D.ArrayObject.pas',
  JS4D.RegExpObject in '..\Source\Core\JS4D.RegExpObject.pas',
  JS4D.SymbolObject in '..\Source\Core\JS4D.SymbolObject.pas',
  JS4D.Errors in '..\Source\Core\JS4D.Errors.pas',
  JS4D.RegExpSyntax in '..\Source\Core\JS4D.RegExpSyntax.pas',
  JS4D.RegExpTranslator in '..\Source\Core\JS4D.RegExpTranslator.pas',
  JS4D.PcreMatcher in '..\Source\Core\JS4D.PcreMatcher.pas',
  JS4D.PcreUtf8Text in '..\Source\Core\JS4D.PcreUtf8Text.pas',
  JS4D.UriCoding in '..\Source\Core\JS4D.UriCoding.pas',
  JS4D.SlotMap in '..\Source\Core\JS4D.SlotMap.pas',
  JS4D.BigNatural in '..\Source\Core\JS4D.BigNatural.pas',
  JS4D.AsciiDigits in '..\Source\Core\JS4D.AsciiDigits.pas',
  JS4D.Binary64 in '..\Source\Core\JS4D.Binary64.pas',
  JS4D.BuiltInLocaleData in '..\Source\Core\JS4D.BuiltInLocaleData.pas',
  JS4D.JsWhiteSpace in '..\Source\Core\JS4D.JsWhiteSpace.pas',
  JS4D.NumberText in '..\Source\Core\JS4D.NumberText.pas',
  JS4D.RegExpCharacters in '..\Source\Core\JS4D.RegExpCharacters.pas',
  JS4D.DecimalConversion in '..\Source\Core\JS4D.DecimalConversion.pas',
  JS4D.NumberFormat in '..\Source\Core\JS4D.NumberFormat.pas',
  JS4D.NumberParse in '..\Source\Core\JS4D.NumberParse.pas',
  JS4D.Tokens in '..\Source\Lexer\JS4D.Tokens.pas',
  JS4D.Lexer in '..\Source\Lexer\JS4D.Lexer.pas',
  JS4D.LexicalCharacters in '..\Source\Lexer\JS4D.LexicalCharacters.pas',
  JS4D.SlashContext in '..\Source\Lexer\JS4D.SlashContext.pas',
  JS4D.AST in '..\Source\Parser\JS4D.AST.pas',
  JS4D.Parser in '..\Source\Parser\JS4D.Parser.pas',
  JS4D.ParserScope in '..\Source\Parser\JS4D.ParserScope.pas',
  JS4D.ParserConstants in '..\Source\Parser\JS4D.ParserConstants.pas',
  JS4D.ParserTypes in '..\Source\Parser\JS4D.ParserTypes.pas',
  JS4D.ParserBase in '..\Source\Parser\JS4D.ParserBase.pas',
  JS4D.ParserPatterns in '..\Source\Parser\JS4D.ParserPatterns.pas',
  JS4D.ParserExpressions in '..\Source\Parser\JS4D.ParserExpressions.pas',
  JS4D.ParserFunctions in '..\Source\Parser\JS4D.ParserFunctions.pas',
  JS4D.ParserRules in '..\Source\Parser\JS4D.ParserRules.pas',
  JS4D.ParserLookahead in '..\Source\Parser\JS4D.ParserLookahead.pas',
  JS4D.PatternConverter in '..\Source\Parser\JS4D.PatternConverter.pas',
  JS4D.PropertyKey in '..\Source\Core\JS4D.PropertyKey.pas',
  JS4D.BinaryData in '..\Source\Runtime\JS4D.BinaryData.pas',
  JS4D.ControlFlow in '..\Source\Runtime\JS4D.ControlFlow.pas',
  JS4D.LexicalStates in '..\Source\Runtime\JS4D.LexicalStates.pas',
  JS4D.JsonSyntax in '..\Source\API\JS4D.JsonSyntax.pas',
  JS4D.Interpreter in '..\Source\Runtime\JS4D.Interpreter.pas',
  JS4D.JsonWriter in '..\Source\API\JS4D.JsonWriter.pas',
  JS4D.Engine in '..\Source\API\JS4D.Engine.pas',
  JS4D.Builtins in '..\Source\Runtime\JS4D.Builtins.pas',
  JS4D.PatternOperations in '..\Source\Runtime\JS4D.PatternOperations.pas',
  JS4D.Tests.Engine in 'JS4D.Tests.Engine.pas',
  JS4D.Tests.Lexer in 'JS4D.Tests.Lexer.pas',
  JS4D.Tests.Parser in 'JS4D.Tests.Parser.pas',
  JS4D.Tests.Builtins in 'JS4D.Tests.Builtins.pas',
  JS4D.Tests.Cancellation in 'JS4D.Tests.Cancellation.pas',
  JS4D.Tests.Limits in 'JS4D.Tests.Limits.pas',
  JS4D.Tests.ArrayLoopLimits in 'JS4D.Tests.ArrayLoopLimits.pas',
  JS4D.Tests.Prototypes in 'JS4D.Tests.Prototypes.pas',
  JS4D.Tests.BuiltinPrototypes in 'JS4D.Tests.BuiltinPrototypes.pas',
  JS4D.Tests.Arguments in 'JS4D.Tests.Arguments.pas',
  JS4D.Tests.MappedArguments in 'JS4D.Tests.MappedArguments.pas',
  JS4D.Tests.Constructors in 'JS4D.Tests.Constructors.pas',
  JS4D.Tests.TryStatement in 'JS4D.Tests.TryStatement.pas',
  JS4D.Tests.PropertyDescriptors in 'JS4D.Tests.PropertyDescriptors.pas',
  JS4D.Tests.GenericArrayMethods in 'JS4D.Tests.GenericArrayMethods.pas',
  JS4D.Tests.ArrayElements in 'JS4D.Tests.ArrayElements.pas',
  JS4D.Tests.ArrayResultCreation in 'JS4D.Tests.ArrayResultCreation.pas',
  JS4D.Tests.ArrayPrototypeSemantics in 'JS4D.Tests.ArrayPrototypeSemantics.pas',
  JS4D.Tests.BuiltinMethodLookup in 'JS4D.Tests.BuiltinMethodLookup.pas',
  JS4D.Tests.BuiltinMethodNames in 'JS4D.Tests.BuiltinMethodNames.pas',
  JS4D.Tests.JsonParse in 'JS4D.Tests.JsonParse.pas',
  JS4D.Tests.Eval in 'JS4D.Tests.Eval.pas',
  JS4D.Tests.FunctionConstructor in 'JS4D.Tests.FunctionConstructor.pas',
  JS4D.Tests.MemberAccess in 'JS4D.Tests.MemberAccess.pas',
  JS4D.Tests.RestrictedProperties in 'JS4D.Tests.RestrictedProperties.pas',
  JS4D.Tests.IdentifierNames in 'JS4D.Tests.IdentifierNames.pas',
  JS4D.Tests.PrimitiveWrappers in 'JS4D.Tests.PrimitiveWrappers.pas',
  JS4D.Tests.PrimitivePrototypeMethods in 'JS4D.Tests.PrimitivePrototypeMethods.pas',
  JS4D.Tests.ObjectPrototypeMethods in 'JS4D.Tests.ObjectPrototypeMethods.pas',
  JS4D.Tests.AssignmentTargets in 'JS4D.Tests.AssignmentTargets.pas',
  JS4D.Tests.StrictEarlyErrors in 'JS4D.Tests.StrictEarlyErrors.pas',
  JS4D.Tests.DeleteIdentifier in 'JS4D.Tests.DeleteIdentifier.pas',
  JS4D.Tests.Destructuring in 'JS4D.Tests.Destructuring.pas',
  JS4D.Tests.ForOf in 'JS4D.Tests.ForOf.pas',
  JS4D.Tests.ForIn in 'JS4D.Tests.ForIn.pas',
  JS4D.Tests.SlotMap in 'JS4D.Tests.SlotMap.pas',
  JS4D.Tests.AsciiDigits in 'JS4D.Tests.AsciiDigits.pas',
  JS4D.Tests.BigNatural in 'JS4D.Tests.BigNatural.pas',
  JS4D.Tests.BuiltInLocales in 'JS4D.Tests.BuiltInLocales.pas',
  JS4D.Tests.JsWhiteSpace in 'JS4D.Tests.JsWhiteSpace.pas',
  JS4D.Tests.NumberHelpers in 'JS4D.Tests.NumberHelpers.pas',
  JS4D.Tests.RegExpEngineLimits in 'JS4D.Tests.RegExpEngineLimits.pas',
  JS4D.Tests.LargeStackCall in 'JS4D.Tests.LargeStackCall.pas',
  JS4D.Tests.PcreUtf8Text in 'JS4D.Tests.PcreUtf8Text.pas',
  JS4D.Tests.ErrorNames in 'JS4D.Tests.ErrorNames.pas',
  JS4D.Tests.WithStatement in 'JS4D.Tests.WithStatement.pas',
  JS4D.Tests.LexicalDeclarations in 'JS4D.Tests.LexicalDeclarations.pas',
  JS4D.Tests.LexicalStates in 'JS4D.Tests.LexicalStates.pas',
  JS4D.Tests.ArrowFunctions in 'JS4D.Tests.ArrowFunctions.pas',
  JS4D.Tests.Support in 'JS4D.Tests.Support.pas',
  JS4D.Tests.Classes in 'JS4D.Tests.Classes.pas',
  JS4D.Tests.Promises in 'JS4D.Tests.Promises.pas',
  JS4D.Tests.Generators in 'JS4D.Tests.Generators.pas',
  JS4D.Tests.AsyncFunctions in 'JS4D.Tests.AsyncFunctions.pas',
  JS4D.Tests.FunctionExpressionNames in 'JS4D.Tests.FunctionExpressionNames.pas',
  JS4D.Tests.FunctionParameters in 'JS4D.Tests.FunctionParameters.pas',
  JS4D.Tests.TemplateLiterals in 'JS4D.Tests.TemplateLiterals.pas',
  JS4D.Tests.SlashContext in 'JS4D.Tests.SlashContext.pas',
  JS4D.Tests.Date in 'JS4D.Tests.Date.pas',
  JS4D.Tests.LocaleFormatting in 'JS4D.Tests.LocaleFormatting.pas',
  JS4D.Tests.BuiltinAttributes in 'JS4D.Tests.BuiltinAttributes.pas',
  JS4D.Tests.LabelledStatements in 'JS4D.Tests.LabelledStatements.pas',
  JS4D.Tests.SyntaxEarlyErrors in 'JS4D.Tests.SyntaxEarlyErrors.pas',
  JS4D.Tests.FunctionDeclarations in 'JS4D.Tests.FunctionDeclarations.pas',
  JS4D.Tests.GlobalDeclarations in 'JS4D.Tests.GlobalDeclarations.pas',
  JS4D.Tests.GlobalObject in 'JS4D.Tests.GlobalObject.pas',
  JS4D.Tests.RegExpSyntax in 'JS4D.Tests.RegExpSyntax.pas',
  JS4D.Tests.ObjectAccessors in 'JS4D.Tests.ObjectAccessors.pas',
  JS4D.Tests.ObjectLiteralExtensions in 'JS4D.Tests.ObjectLiteralExtensions.pas',
  JS4D.Tests.Operators in 'JS4D.Tests.Operators.pas',
  JS4D.Tests.NullishAndSeparators in 'JS4D.Tests.NullishAndSeparators.pas',
  JS4D.Tests.PropertyOrder in 'JS4D.Tests.PropertyOrder.pas',
  JS4D.Tests.UriCoding in 'JS4D.Tests.UriCoding.pas',
  JS4D.Tests.GenericArrayMutators in 'JS4D.Tests.GenericArrayMutators.pas',
  JS4D.Tests.LexicalGrammar in 'JS4D.Tests.LexicalGrammar.pas',
  JS4D.Tests.ArrayIterationLength in 'JS4D.Tests.ArrayIterationLength.pas',
  JS4D.Tests.RegExpMatching in 'JS4D.Tests.RegExpMatching.pas',
  JS4D.Tests.RegExpAccessors in 'JS4D.Tests.RegExpAccessors.pas',
  JS4D.Tests.RegExpPatternSemantics in 'JS4D.Tests.RegExpPatternSemantics.pas',
  JS4D.Tests.NumberFormat in 'JS4D.Tests.NumberFormat.pas',
  JS4D.Tests.FunctionObjects in 'JS4D.Tests.FunctionObjects.pas',
  JS4D.Tests.NumberParsing in 'JS4D.Tests.NumberParsing.pas',
  JS4D.Tests.JsonStringify in 'JS4D.Tests.JsonStringify.pas',
  JS4D.Tests.JsonReviver in 'JS4D.Tests.JsonReviver.pas',
  JS4D.Tests.MathFunctions in 'JS4D.Tests.MathFunctions.pas',
  JS4D.Tests.CaseMapping in 'JS4D.Tests.CaseMapping.pas',
  JS4D.Tests.Es2015Library in 'JS4D.Tests.Es2015Library.pas',
  JS4D.Tests.ErrorObjects in 'JS4D.Tests.ErrorObjects.pas',
  JS4D.Tests.StrictThis in 'JS4D.Tests.StrictThis.pas',
  JS4D.Tests.GenericEs2015ArrayMethods in 'JS4D.Tests.GenericEs2015ArrayMethods.pas',
  JS4D.Tests.ArrayStatics in 'JS4D.Tests.ArrayStatics.pas',
  JS4D.Tests.ArrayIterators in 'JS4D.Tests.ArrayIterators.pas',
  JS4D.Tests.StringArgumentConversion in 'JS4D.Tests.StringArgumentConversion.pas',
  JS4D.Tests.FunctionSourceText in 'JS4D.Tests.FunctionSourceText.pas',
  JS4D.Tests.StringEs2015Methods in 'JS4D.Tests.StringEs2015Methods.pas',
  JS4D.Tests.Symbols in 'JS4D.Tests.Symbols.pas',
  JS4D.Tests.IteratorProtocol in 'JS4D.Tests.IteratorProtocol.pas',
  JS4D.Tests.RegExpProtocol in 'JS4D.Tests.RegExpProtocol.pas',
  JS4D.Tests.LibraryMethods in 'JS4D.Tests.LibraryMethods.pas',
  JS4D.Tests.Collections in 'JS4D.Tests.Collections.pas',
  JS4D.Tests.TypedArrays in 'JS4D.Tests.TypedArrays.pas',
  JS4D.Tests.Proxy in 'JS4D.Tests.Proxy.pas',
  JS4D.Tests.SparseArrays in 'JS4D.Tests.SparseArrays.pas',
  JS4D.Tests.PropertyKeys in 'JS4D.Tests.PropertyKeys.pas',
  JS4D.Tests.ArrayConversion in 'JS4D.Tests.ArrayConversion.pas',
  JS4D.Tests.DeepPrototypeChains in 'JS4D.Tests.DeepPrototypeChains.pas',
  JS4D.Tests.SourceNesting in 'JS4D.Tests.SourceNesting.pas',
  JS4D.Tests.LongChains in 'JS4D.Tests.LongChains.pas',
  JS4D.Tests.ProtoAccessor in 'JS4D.Tests.ProtoAccessor.pas',
  JS4D.Tests.ProxyLimits in 'JS4D.Tests.ProxyLimits.pas',
  JS4D.Tests.HotPathSemantics in 'JS4D.Tests.HotPathSemantics.pas',
  JS4D.Tests.EngineLifetime in 'JS4D.Tests.EngineLifetime.pas',
  JS4D.Tests.GarbageCollection in 'JS4D.Tests.GarbageCollection.pas';

begin
  ReportMemoryLeaksOnShutdown := True;

  try
    TDUnitX.CheckCommandLine;

    const Runner = TDUnitX.CreateRunner;
    Runner.UseRTTI := True;

    const Logger = TDUnitXConsoleLogger.Create(True);
    Runner.AddLogger(Logger);

    const NUnitLogger = TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile);
    Runner.AddLogger(NUnitLogger);

    const Results = Runner.Execute;

    if not Results.AllPassed then
      System.ExitCode := EXIT_ERRORS;

    {$IFNDEF CI}
    if TDUnitX.Options.ExitBehavior = TDUnitXExitBehavior.Pause then
    begin
      System.Write('Done.. press <Enter> key to quit.');
      System.Readln;
    end;
    {$ENDIF}
  except
    on E: Exception do
    begin
      System.Writeln(E.ClassName, ': ', E.Message);
      System.ExitCode := EXIT_ERRORS;
    end;
  end;
end.
