# Báo cáo POC — Bank Notification Reader (Apple Shortcuts)

Ngày: 2026-12-03 · Nhánh: `claude/bank-notification-poc-o8ld22`

---

## 1. Kết luận ngắn gọn

| Câu hỏi POC | Kết luận |
|---|---|
| Shortcuts tự động **đọc push notification** của app ngân hàng? | **KHÔNG.** iOS không có API/trigger công khai cho việc này. |
| Có nguồn dữ liệu iOS **cho phép** tự động hóa không? | **CÓ — qua SMS/Email biến động số dư** (trigger *Message*/*Email*). |
| Chuyển dữ liệu Shortcuts → Flutter? | **CÓ**, qua URL scheme `banktx://` (đã kiểm chứng phần giải mã dữ liệu). |
| Parse → chuẩn hóa → đọc thành tiếng? | **CÓ**, logic đã chạy & test thật (40/40 test pass). |
| Gửi giao dịch lên backend `/notify`? | **CÓ**, test live `200 {"ok":true,"parsed":true}` (mục 6b). |

**Mức độ khả thi tổng thể:** Khả thi **có điều kiện**. Dự án chạy được với mô
hình *nguồn SMS/Email tự động + fallback thủ công*, **không** chạy được với kỳ
vọng "tự bắt mọi push notification của app ngân hàng".

---

## 2. Điều iOS KHÔNG cho phép (giới hạn nền tảng, không thể lách bằng cách hợp lệ)

1. **Không đọc được notification của app khác.** Không có API công khai, cũng
   không có trigger Shortcuts nào kích hoạt khi một app khác (app ngân hàng)
   bắn push notification, hay đọc nội dung notification đó. Đây là ranh giới
   sandbox/quyền riêng tư của iOS.
2. **Không có trigger "notification received".** Danh sách trigger của Personal
   Automation gồm: Time of Day, Alarm, Sleep, **Message**, **Email**, Wi‑Fi,
   Bluetooth, NFC, Focus, Battery, Charger, App mở/đóng… — **không** có mục
   "khi có thông báo".
3. **Không dùng API private / không giả lập quyền Notification Center** — đúng
   theo ràng buộc spec mục 7. (Các "giải pháp" kiểu Notification Service
   Extension chỉ sửa được notification *của chính app mình*, không đọc app khác.)

→ Hệ quả thiết kế: **bước thu thập đầu vào phải dựa trên nguồn iOS cho phép**
(SMS/Email) hoặc **thao tác thủ công** (copy/share/nhập tay). Không thể hứa
"tự động 100% với mọi ngân hàng".

---

## 3. Điều iOS CHO PHÉP (các đường đi khả thi)

| Nguồn vào | Cơ chế iOS | Tự động? | Điều kiện |
|---|---|---|---|
| **SMS brandname** (VCB, MB…) | Automation trigger **Message** + *Run Immediately* | Gần tự động | Ngân hàng còn gửi SMS biến động; cần kiểm chứng "chạy không chạm tay" theo iOS version |
| **Email biến động** | Automation trigger **Email** | Gần tự động | Ngân hàng gửi email giao dịch |
| **Share Sheet / Copy** | Shortcut nhận Text | Thủ công | Luôn chạy được |
| **Nhập tay trong app** | Tab "Nhập thử" | Thủ công | Luôn chạy được; dùng kiểm thử Parser |

> ⚠️ **Cảnh báo thực tế VN:** nhiều ngân hàng đã **giảm/bỏ SMS biến động** để
> cắt chi phí, chuyển sang push OTT trong app. Nếu ngân hàng của người dùng
> **chỉ còn push notification**, đường tự động (Phương án 1) **không áp dụng**,
> chỉ còn thủ công. Cần xác nhận theo từng ngân hàng + gói dịch vụ của user.

---

## 4. Điểm CẦN kiểm chứng trên thiết bị thật (chưa thể khẳng định chắc)

Những điểm sau phụ thuộc phiên bản iOS cụ thể, cần test trên iPhone thật:

1. Automation **Message** có chạy **hoàn toàn không cần chạm tay** không
   (*Run Immediately*), và khi **máy đang khóa** thì hành vi ra sao (chạy ngay
   hay xếp hàng chờ mở khóa).
2. Action **Open URLs** mở app từ automation khi màn hình khóa — có thể bị iOS
   trì hoãn.
3. Chất lượng **giọng đọc tiếng Việt** của `flutter_tts`/AVSpeechSynthesizer
   (phụ thuộc giọng `vi-VN` đã cài trên máy).
4. Đọc khi app ở **nền / chế độ im lặng** (cần bật Background Audio — đã nêu
   trong `ios_integration/Info.plist.snippet.xml`).

---

## 5. Đã chứng minh được trong POC này (chạy thật, verify được)

Chạy trên Dart SDK (độc lập nền tảng), **không bịa kết quả**:

- **Parser (Module B)** — `poc/parser/`: nhận diện ngân hàng, số tiền, chiều
  vào/ra (theo dấu +/- và từ khóa), số dư, thời gian, nội dung; có độ tin cậy
  + cảnh báo. **40/40 unit test pass** với định dạng thật của VCB, Techcombank,
  MB, ACB, BIDV và các ca lỗi.
- **Pipeline dữ liệu Shortcut → app** — `bin/deeplink_demo.dart`: giải mã đúng
  URL `banktx://add?text=…` (y hệt `IntakeService` trong app) → JSON chuẩn hóa
  → câu đọc tiếng Việt.
- **Câu đọc TTS (Module D, phần logic)** — chuyển số tiền sang chữ tiếng Việt
  ("năm mươi triệu đồng") + dựng câu đọc.

Cách tái lập (xem `poc/README.md`):
```
cd poc/parser && dart pub get && dart test        # 40/40 pass
dart run bin/demo.dart                             # pipeline mẫu
dart run bin/deeplink_demo.dart                    # giải mã deep link
```

---

## 6. Phần CHƯA chứng minh được ở đây (cần máy Mac + iPhone)

Môi trường build hiện tại là **Linux cloud, không có Xcode/iOS simulator và
chưa gắn máy của người dùng**, nên các bước sau là **nhiệm vụ thủ công** của
người dùng, đã kèm hướng dẫn chính xác:

- `flutter build ios` / chạy trên thiết bị (mã nguồn app ở `poc/flutter_app/`).
- flutter_tts phát âm thanh thật.
- iOS mở app bằng URL scheme từ Shortcut.
- Automation **Message** bắn thật từ một SMS ngân hàng thật.

→ **Tiêu chí nghiệm thu POC** ("một giao dịch thực tế từ nguồn iOS cho phép đi
qua Shortcut, vào app, được đọc thành tiếng") **chỉ hoàn tất khi chạy chuỗi
on-device** theo `shortcuts/README.md` Phương án 1 (SMS). Phần logic & dữ liệu
dẫn tới bước đó đã được chứng minh ở mục 5.

---

## 6b. Tích hợp backend/webhook (bổ sung theo yêu cầu)

Đã thêm `WebhookService` (`flutter_app/lib/services/webhook_service.dart`):
mỗi giao dịch mới (sau khi lưu, chống trùng) được POST lên backend
`.../notify` theo **đúng contract người dùng cung cấp**:

- Header: `Authorization: Bearer <secret>` + `Content-Type: application/json`.
- Body: `{ id, package, title, text, posted_at(ms), device }` — **backend tự
  parse trường `text`**; app gửi nội dung thô + metadata.
- **Bảo mật:** URL và token **không** hard-code, **không** commit vào git;
  nhập trong Cài đặt, lưu cục bộ (`shared_preferences`).

### Kết quả kiểm chứng live — ĐÃ THÔNG (đã được user cho phép gửi thử)

Token đúng là `Bearer <token>` (có dấu `!` ở cuối — ban đầu thiếu ký tự này
nên 401). **Token KHÔNG được lưu trong repo.** Kết quả test thật:

| Request | Phản hồi |
|---|---|
| `GET /health` | `200 {"ok":true}` |
| `POST /notify` giao dịch mới | `200 {"ok":true,"parsed":true,"duplicate":false}` ✅ |
| `POST /notify` gửi lại cùng `id` | `200 {"ok":true,"duplicate":true}` ✅ chống trùng |
| `POST /notify` text không có tiền | `200 {"ok":true,"parsed":false}` (vào bảng unparsed) |

→ **Đường dữ liệu tới backend đã chứng minh end-to-end.** Backend tự parse
trường `text` và chống trùng theo `id` (hoặc nội dung nếu bỏ `id`). Phần còn
lại để đóng nghiệm thu là **iOS Shortcut đưa được nội dung thông báo vào
`text`** — xem `shortcuts/README.md` Kiểu A.

### ⚠️ Phát hiện kiến trúc quan trọng

Schema backend (`package: "com.vcb.mobile"`, `device: "Samsung-A52"`,
`text` = notification thô) là định dạng điển hình của **app Android dùng
`NotificationListenerService`** forward notification về server.

- **Android ĐỌC ĐƯỢC notification của app ngân hàng khác** → đây mới là đường
  **auto-capture thật** mà spec mong muốn. Backend của bạn đang hướng Android.
- **iOS KHÔNG làm được việc này** (mục 2). Trên iOS, app chỉ fill `text` =
  SMS/nội dung nhập tay/share; không thể tự bắt push của app ngân hàng.

**Khuyến nghị:** nếu yêu cầu cốt lõi là *tự động bắt mọi biến động số dư*, nền
tảng đúng là **Android** (notification listener → `/notify`), không phải iOS +
Shortcuts. iOS chỉ nên coi là nguồn phụ (SMS/thủ công). Xem thêm mục 7.

## 7. Khuyến nghị bước tiếp theo

1. **Xác nhận nguồn dữ liệu theo ngân hàng của user**: còn SMS biến động không?
   Nếu không → chốt mô hình thủ công (Share Sheet + nhập tay) cho MVP.
2. Chạy nghiệm thu on-device Phương án 1 trên 1 iPhone thật để đóng mục 4.
3. Nếu cần tự động mạnh hơn push-only: cân nhắc **backend** (webhook từ ngân
   hàng có hỗ trợ, vd cổng thanh toán/tài khoản doanh nghiệp) — nằm ngoài khả
   năng của Shortcuts thuần.
4. Mở rộng bộ mẫu Parser bằng thông báo **thật** của user để tăng độ phủ.
