import 'package:bank_parser/bank_parser.dart';
import 'package:flutter/material.dart';

import 'services/database.dart';
import 'services/intake_service.dart';
import 'services/tts_service.dart';
import 'services/webhook_service.dart';
import 'ui/dashboard_screen.dart';
import 'ui/history_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/manual_input_screen.dart';

late final TtsService tts;
late final IntakeService intake;
final db = TxDatabase.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tts = TtsService();
  await tts.init();
  intake = IntakeService();
  runApp(const App());
}

/// Thông báo toàn cục để các màn hình refresh khi có giao dịch mới.
final ValueNotifier<int> txRevision = ValueNotifier(0);

/// Xử lý một giao dịch mới nhận được: lưu (chống trùng) + đọc (nếu bật).
Future<void> handleIncoming(Transaction t, {BuildContext? context}) async {
  final inserted = await db.insert(t);
  txRevision.value++;
  if (inserted && tts.autoRead) {
    await tts.speakTransaction(t);
  }
  // Đẩy lên backend (nếu đã bật trong Cài đặt). Lỗi mạng không chặn luồng.
  if (inserted) {
    final cfg = await WebhookConfig.load();
    if (cfg.enabled) await WebhookService.send(cfg, t);
  }
  if (context != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(inserted
          ? 'Đã lưu: ${buildSummaryLine(t)}'
          : 'Giao dịch trùng — bỏ qua'),
    ));
  }
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Bắt URL scheme từ Shortcuts.
    intake.start((t) => handleIncoming(t));
  }

  @override
  void dispose() {
    intake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = const [
      DashboardScreen(),
      HistoryScreen(),
      ManualInputScreen(),
      SettingsScreen(),
    ];
    return MaterialApp(
      title: 'Bank Notification Reader',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: Scaffold(
        body: SafeArea(child: screens[_tab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.dashboard_outlined), label: 'Tổng quan'),
            NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined), label: 'Lịch sử'),
            NavigationDestination(
                icon: Icon(Icons.edit_note), label: 'Nhập thử'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined), label: 'Cài đặt'),
          ],
        ),
      ),
    );
  }
}
