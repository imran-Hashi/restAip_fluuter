import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GitHubMiniApp());

    // Verify main screen exists
    expect(find.text('GitHub Profile Viewer'), findsOneWidget);

    // Verify search field exists
    expect(find.byType(TextField), findsOneWidget);

    // Verify button exists
    expect(find.text('Open Profile'), findsOneWidget);
  });
}
