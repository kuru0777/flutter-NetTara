import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nettara/ui/widgets/settings/support_card.dart';

void main() {
  Widget wrap(Widget child) =>
      MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));

  group('Destek kartı', () {
    testWidgets('web sitesi adresi ekranda görünür', (tester) async {
      await tester.pumpWidget(wrap(const SupportCard(isDark: false)));

      // Eski sürüm "Daha fazla bilgi ve güncellemeler için" yazıyordu;
      // kullanıcı nereye gideceğini göremiyordu.
      expect(find.text('mehmetkuru.org.tr'), findsOneWidget);
    });

    testWidgets('e-posta karta dokununca panoya kopyalanır', (tester) async {
      String? copied;
      _mockClipboard(tester, onCopy: (text) => copied = text);

      await tester.pumpWidget(wrap(const SupportCard(isDark: false)));
      await tester.tap(find.text('E-posta Desteği'));
      await tester.pumpAndSettle();

      expect(copied, SupportCard.supportEmail);
      expect(find.textContaining('panoya kopyalandı'), findsOneWidget);
    });

    testWidgets('tarayıcı açılırsa uyarı gösterilmez', (tester) async {
      final launched = <String>[];
      _mockUrlLauncher(
        tester,
        onLaunch: (url) {
          launched.add(url);
          return true;
        },
      );
      _mockClipboard(tester);

      await tester.pumpWidget(wrap(const SupportCard(isDark: false)));
      await tester.tap(find.text('Web Sitesi'));
      await tester.pumpAndSettle();

      expect(launched, [SupportCard.websiteUrl]);
      expect(find.textContaining('Tarayıcı açılamadı'), findsNothing);
    });

    testWidgets('tarayıcı açılamazsa kullanıcı sessizce bırakılmaz', (
      tester,
    ) async {
      // Eski sürüm `canLaunchUrl` false dönerse hiçbir şey yapmıyordu:
      // kullanıcı butona basıyor ve ekranda hiçbir şey olmuyordu.
      _mockUrlLauncher(tester, onLaunch: (_) => false);
      String? copied;
      _mockClipboard(tester, onCopy: (text) => copied = text);

      await tester.pumpWidget(wrap(const SupportCard(isDark: false)));
      await tester.tap(find.text('Web Sitesi'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Tarayıcı açılamadı'), findsOneWidget);
      // Kullanıcı adrese elle ulaşabilsin diye panoya kopyalanır.
      expect(copied, SupportCard.websiteUrl);
    });

    testWidgets('platform kanalı hata fırlatsa da uygulama çökmez', (
      tester,
    ) async {
      _mockUrlLauncher(
        tester,
        onLaunch: (_) => throw PlatformException(code: 'x'),
      );
      _mockClipboard(tester);

      await tester.pumpWidget(wrap(const SupportCard(isDark: false)));
      await tester.tap(find.text('Web Sitesi'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Tarayıcı açılamadı'), findsOneWidget);
    });

    test('web adresi https kullanır', () {
      // http üzerinden açmak tarayıcıda güvenlik uyarısı üretir.
      expect(SupportCard.websiteUrl, startsWith('https://'));
      expect(Uri.tryParse(SupportCard.websiteUrl), isNotNull);
    });
  });
}

/// url_launcher platform kanalını taklit eder.
void _mockUrlLauncher(
  WidgetTester tester, {
  required bool Function(String url) onLaunch,
}) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    final url = (call.arguments as Map)['url'] as String;
    switch (call.method) {
      case 'launch':
        return onLaunch(url);
      case 'canLaunch':
        return true;
      default:
        return null;
    }
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
}

/// Pano kanalını taklit eder; kopyalanan metni [onCopy] ile bildirir.
void _mockClipboard(WidgetTester tester, {void Function(String text)? onCopy}) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        onCopy?.call((call.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}
