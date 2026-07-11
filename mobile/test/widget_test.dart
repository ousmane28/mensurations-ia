import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mensurations_ia/main.dart';

void main() {
  testWidgets('Marem demarre sur le splash screen', (tester) async {
    await tester.pumpWidget(const MensurationsApp());
    await tester.pump();

    expect(find.text('Marem'), findsOneWidget);
    expect(find.byIcon(Icons.straighten), findsOneWidget);
  });
}
