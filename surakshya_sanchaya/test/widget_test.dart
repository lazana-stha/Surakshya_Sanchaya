import 'package:flutter_test/flutter_test.dart';

import 'package:surakshya_sanchaya/main.dart';

void main() {
  testWidgets('App renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SurakshyaSanchayaApp());

    expect(find.text('सुरक्षा सञ्चय'), findsOneWidget);
    expect(find.text('कस्तो विपद् परेको छ?'), findsOneWidget);
  });
}
