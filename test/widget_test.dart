
import 'package:flutter_test/flutter_test.dart';
import 'package:backit/main.dart';

void main() {
  testWidgets('BACKIT app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const BackitApp());

    expect(find.text('BACKIT'), findsOneWidget);
  });
}
