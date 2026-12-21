import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:surakshya_sanchaya/l10n/app_strings.dart';
import 'package:surakshya_sanchaya/screens/login_screen.dart';
import 'package:surakshya_sanchaya/screens/signup_screen.dart';

Widget _withLocalizations(Widget child) {
  return MaterialApp(
    locale: const Locale('ne'),
    supportedLocales: const [Locale('ne'), Locale('en')],
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );
}

TextFormField _field(WidgetTester tester, int index) {
  return tester.widget<TextFormField>(find.byType(TextFormField).at(index));
}

EditableText _editable(WidgetTester tester, int index) {
  return tester.widget<EditableText>(
    find.descendant(
      of: find.byType(TextField).at(index),
      matching: find.byType(EditableText),
    ),
  );
}

Future<void> _selectAll(WidgetTester tester, int index) async {
  final field = find.byType(TextFormField).at(index);
  await tester.tap(field);
  await tester.pump();
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pump();
}

void main() {
  testWidgets('login email and password can be typed, deleted and replaced', (
    tester,
  ) async {
    await tester.pumpWidget(_withLocalizations(const LoginScreen()));

    final email = find.byType(TextFormField).at(0);
    final password = find.byType(TextFormField).at(1);

    await tester.tap(email);
    await tester.enterText(email, 'user@example.com');
    await tester.pump();
    expect(_field(tester, 0).controller!.text, 'user@example.com');

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_field(tester, 0).controller!.text, 'user@example.co');

    await _selectAll(tester, 1);
    await tester.enterText(password, 'firstpass');
    await tester.pump();
    expect(_field(tester, 1).controller!.text, 'firstpass');

    await _selectAll(tester, 1);
    await tester.enterText(password, 'replaced');
    await tester.pump();
    expect(_field(tester, 1).controller!.text, 'replaced');

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_field(tester, 1).controller!.text, 'replace');

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(_editable(tester, 1).obscureText, isFalse);
    expect(_field(tester, 1).controller!.text, 'replace');

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    expect(_editable(tester, 1).obscureText, isTrue);
    expect(_field(tester, 1).controller!.text, 'replace');
  });

  testWidgets('login shows useful validation messages', (tester) async {
    await tester.pumpWidget(_withLocalizations(const LoginScreen()));

    await tester.tap(find.text('लग इन गर्नुहोस्'));
    await tester.pump();

    expect(find.text('यो फिल्ड आवश्यक छ।'), findsNWidgets(2));
  });

  testWidgets('registration fields edit independently', (tester) async {
    await tester.pumpWidget(_withLocalizations(const SignUpScreen()));

    expect(find.byType(TextFormField), findsNWidgets(4));

    await tester.enterText(find.byType(TextFormField).at(0), 'Test User');
    await tester.enterText(find.byType(TextFormField).at(1), 'test@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.pump();

    expect(_field(tester, 0).controller!.text, 'Test User');
    expect(_field(tester, 1).controller!.text, 'test@example.com');
    expect(_field(tester, 2).controller!.text, 'password123');
    expect(_field(tester, 3).controller!.text, 'password123');

    final confirm = find.byType(TextFormField).at(3);
    await tester.tap(confirm);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(_field(tester, 3).controller!.text.length, 10);
    expect(_field(tester, 3).controller!.text, isNot('password123'));
    expect(_field(tester, 2).controller!.text, 'password123');

    await tester.tap(find.byIcon(Icons.visibility_outlined).first);
    await tester.pump();
    expect(_editable(tester, 2).obscureText, isFalse);
    expect(_editable(tester, 3).obscureText, isTrue);
    expect(_field(tester, 3).controller!.text.length, 10);
  });
}
