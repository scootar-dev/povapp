import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pov_customer/data/chat_repository.dart';
import 'package:pov_customer/main.dart';
import 'package:pov_customer/state/chat_state.dart';
import 'package:pov_customer/widgets/typing_indicator.dart';

void main() {
  Widget buildApp() {
    return ProviderScope(
      overrides: [
        chatRepositoryProvider.overrideWithValue(OfflineChatRepository()),
      ],
      child: const PovCustomerApp(),
    );
  }

  testWidgets('POV Customer smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.text('POV STUDIO'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
  });

  testWidgets('chatbot membuka halaman dan menampilkan typing indicator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bantuan POV Studio'));
    await tester.pumpAndSettle();
    expect(find.text('Asisten POV Studio'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'cara cetak foto');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    expect(find.byType(TypingIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.textContaining('A4'), findsWidgets);
  });
}
