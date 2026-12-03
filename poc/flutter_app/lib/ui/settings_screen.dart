import 'package:flutter/material.dart';

import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const _SectionHeader('Đọc thông báo'),
        SwitchListTile(
          title: const Text('Tự động đọc khi có giao dịch'),
          value: tts.autoRead,
          onChanged: (v) {
            setState(() => tts.autoRead = v);
            tts.save();
          },
        ),
        SwitchListTile(
          title: const Text('Đọc nội dung chuyển khoản'),
          value: tts.speakContent,
          onChanged: (v) {
            setState(() => tts.speakContent = v);
            tts.save();
          },
        ),
        SwitchListTile(
          title: const Text('Đọc số dư'),
          value: tts.speakBalance,
          onChanged: (v) {
            setState(() => tts.speakBalance = v);
            tts.save();
          },
        ),
        ListTile(
          title: const Text('Âm lượng'),
          subtitle: Slider(
            value: tts.volume,
            onChanged: (v) {
              setState(() => tts.volume = v);
              tts.save();
            },
          ),
        ),
        ListTile(
          title: const Text('Tốc độ đọc'),
          subtitle: Slider(
            value: tts.rate,
            onChanged: (v) {
              setState(() => tts.rate = v);
              tts.save();
            },
          ),
        ),
        ListTile(
          trailing: const Icon(Icons.play_arrow),
          title: const Text('Nghe thử'),
          onTap: () => tts.speakRaw(
              'Vietcombank. Tiền vào năm mươi triệu đồng. Số dư một trăm hai mươi triệu đồng.'),
        ),
        const _SectionHeader('Apple Shortcuts'),
        const ListTile(
          leading: Icon(Icons.ios_share),
          title: Text('Cấu hình Shortcut'),
          subtitle: Text(
              'URL scheme: banktx://add?text=<nội dung>&source=shortcuts\n'
              'Xem hướng dẫn tạo Shortcut trong tài liệu dự án.'),
          isThreeLine: true,
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}
