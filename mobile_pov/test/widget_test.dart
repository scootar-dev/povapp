import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/main.dart';

void main() {
  testWidgets('POV Customer smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PovCustomerApp()));
    await tester.pumpAndSettle();
    expect(find.text('POV STUDIO'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
  });

  testWidgets('chatbot FAQ merespons pertanyaan', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PovCustomerApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bantuan POV Studio'));
    await tester.pumpAndSettle();
    expect(find.text('Asisten POV Studio'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'cara cetak foto');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.textContaining('A4'), findsWidgets);
  });
}
