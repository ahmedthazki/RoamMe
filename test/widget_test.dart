
import 'package:flutter_test/flutter_test.dart';
import 'package:roam_me/main.dart';

void main() {
  testWidgets('RoamMe app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const RoamMeApp());

    expect(find.text('RoamMe'), findsOneWidget);
  });
}
