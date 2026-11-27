// Tree Rat widget tests

import 'package:flutter_test/flutter_test.dart';
import 'package:tree_rat/main.dart';

void main() {
  testWidgets('Tree Rat app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Note: Camera functionality requires platform integration,
    // so this is a minimal smoke test.
    cameras = []; // Initialize with empty camera list for testing
    await tester.pumpWidget(const TreeRatApp());
    
    // Verify app loads without crashing
    expect(find.byType(TreeRatApp), findsOneWidget);
  });
}
