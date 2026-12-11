import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:blue_shield/main.dart';
import 'package:blue_shield/anti_scam_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('blue_shield/share');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  String? pending;
  int reads = 0;

  setUp(() {
    pending = null;
    reads = 0;

    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'takeSharedText') {
        reads++;
        final text = pending;
        pending = null;
        return text;
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      const BlueShieldApp.test(
        home: Scaffold(body: Center(child: Text('TEST HOME'))),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> share(WidgetTester tester, String text) async {
    pending = text;
    await messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('shareAvailable'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Normal startup', (tester) async {
    await start(tester);
    expect(find.text('TEST HOME'), findsOneWidget);
    expect(find.byType(AntiScamPage), findsNothing);
    expect(reads, greaterThan(0));
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Cold startup share', (tester) async {
    pending = '保證獲利';
    await start(tester);
    expect(find.byType(AntiScamPage), findsOneWidget);
    expect(
      tester.widget<AntiScamPage>(find.byType(AntiScamPage)).sharedText,
      '保證獲利',
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Warm share', (tester) async {
    await start(tester);
    await share(tester, '你好');
    expect(find.byType(AntiScamPage), findsOneWidget);
    expect(
      tester.widget<AntiScamPage>(find.byType(AntiScamPage)).sharedText,
      '你好',
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Repeated share replaces previous page', (tester) async {
    await start(tester);
    await share(tester, '第一則訊息');
    await share(tester, '第二則訊息');
    expect(find.byType(AntiScamPage, skipOffstage: false), findsOneWidget);
    expect(
      tester.widget<AntiScamPage>(find.byType(AntiScamPage)).sharedText,
      '第二則訊息',
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('TEST HOME'), findsOneWidget);
    expect(find.byType(AntiScamPage), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Blank share rejected', (tester) async {
    await start(tester);
    await share(tester, '   ');
    expect(find.byType(AntiScamPage), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Oversized share rejected', (tester) async {
    await start(tester);
    await share(tester, List.filled(10001, 'A').join());
    expect(find.byType(AntiScamPage), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('Invalid share preserves valid page', (tester) async {
    await start(tester);
    await share(tester, '保證獲利');
    await share(tester, '   ');
    expect(
      tester.widget<AntiScamPage>(find.byType(AntiScamPage)).sharedText,
      '保證獲利',
    );
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}
