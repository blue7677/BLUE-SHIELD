import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/anti_scam_page.dart';

void main() {
  Future<void> openPage(WidgetTester tester, {String? sharedText}) async {
    await tester.pumpWidget(
      MaterialApp(home: AntiScamPage(sharedText: sharedText)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Shared scam text is analyzed', (tester) async {
    await openPage(tester, sharedText: '保證獲利，穩賺不賠');
    await tester.scrollUntilVisible(
      find.text('高風險'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('高風險'), findsOneWidget);
  });

  testWidgets('Shared ordinary text is analyzed', (tester) async {
    await openPage(tester, sharedText: '你好');
    await tester.scrollUntilVisible(
      find.text('低風險特徵'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('低風險特徵'), findsOneWidget);
  });

  testWidgets('Empty shared text is rejected', (tester) async {
    await openPage(tester, sharedText: '   ');
    expect(find.textContaining('規則風險分數：'), findsNothing);
  });

  testWidgets('Oversized shared text is rejected', (tester) async {
    await openPage(tester, sharedText: List.filled(10001, 'A').join());
    expect(find.textContaining('規則風險分數：'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('Editing clears the old report', (tester) async {
    await openPage(tester, sharedText: '保證獲利');
    await tester.scrollUntilVisible(
      find.text('高風險'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('高風險'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(TextField),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byType(TextField), '你好');
    await tester.pumpAndSettle();
    expect(find.textContaining('規則風險分數：'), findsNothing);
  });

  testWidgets('Clipboard text is analyzed on request', (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return {'text': '保證獲利'};
      }
      return null;
    });

    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await openPage(tester);
    await tester.ensureVisible(find.text('貼上並分析'));
    await tester.tap(find.text('貼上並分析'));
    await tester.pumpAndSettle();
    expect(find.text('高風險'), findsOneWidget);
  });
}
