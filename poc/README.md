# Bank Notification Reader — POC

Proof of Concept cho phương án **Flutter + Apple Shortcuts**. Mục tiêu POC:
chứng minh đường đi dữ liệu *nguồn iOS cho phép → Shortcut → app → đọc thành
tiếng*, và **báo cáo rõ giới hạn thực tế của iOS** trước khi làm app đầy đủ.

👉 **Đọc trước:** [`POC_REPORT.md`](./POC_REPORT.md) — kết luận khả thi + giới hạn.

## Cấu trúc

```
poc/
├─ POC_REPORT.md         # Báo cáo khả thi + giới hạn iOS (quan trọng nhất)
├─ parser/               # Module B — lõi parser Dart THUẦN, có unit test chạy được
│  ├─ lib/               # bank_parser, transaction, money, voice
│  ├─ bin/demo.dart      # pipeline: raw -> JSON -> câu đọc
│  ├─ bin/deeplink_demo.dart  # giải mã banktx:// như app làm
│  └─ test/              # 40 unit test (VCB/TCB/MB/ACB/BIDV + ca lỗi)
├─ flutter_app/          # App Flutter (build trên macOS/Xcode)
│  └─ lib/               # main, services (db/tts/intake/webhook), ui (4 tab)
├─ ios_integration/      # Info.plist snippet, AppDelegate, App Intent mẫu
└─ shortcuts/            # Recipe dựng Shortcut + 3 phương án nhập liệu
```

## Chạy phần kiểm chứng được ngay (cần Dart SDK ≥ 3.0)

```bash
cd poc/parser
dart pub get
dart test                      # => 40/40 pass
dart run bin/demo.dart         # pipeline với 3 mẫu
dart run bin/deeplink_demo.dart
dart run bin/demo.dart "MB: +1,000,000VND 10:00 03/12/2026 SD: 2,000,000VND ND: test"
```

## Build app Flutter (cần macOS + Xcode + iPhone)

```bash
cd poc/flutter_app
flutter pub get
flutter run                    # chạy trên thiết bị/simulator
```
Sau đó làm theo `shortcuts/README.md` và `ios_integration/` để nối Shortcut.

## Ranh giới của POC

- **Chứng minh được (đã chạy thật):** parser, chuẩn hóa JSON, giải mã deep
  link, sinh câu đọc tiếng Việt.
- **Cần thiết bị thật để đóng:** build iOS, phát âm thanh, iOS mở app qua URL,
  automation Message bắn từ SMS thật. Xem `POC_REPORT.md` mục 4 & 6.
