# Shortcut mẫu — Bank Notification Reader

> Không thể đóng gói sẵn file `.shortcut` (định dạng nhị phân có ký số của
> Apple). Dưới đây là **recipe dựng tay** trên app Shortcuts, kèm đúng các
> giới hạn iOS.

## Cách nối dữ liệu vào app (dùng cho POC)

App đăng ký URL scheme `banktx`. Shortcut chỉ cần mở URL:

```
banktx://add?source=shortcuts&text=<NỘI_DUNG_ĐÃ_URL_ENCODE>
```

App bắt URL (qua plugin `app_links`) → parse → lưu SQLite → đọc bằng TTS.

---

## Phương án 1 — TỰ ĐỘNG từ SMS biến động số dư (nguồn iOS cho phép)

Dùng được **nếu ngân hàng của bạn gửi biến động qua SMS brandname**
(vd "Vietcombank", "MB"...). Đây là nguồn dữ liệu iOS cho phép tự động hóa.

1. App **Shortcuts** → tab **Automation** → **＋** → **Create Personal Automation**.
2. Chọn trigger **Message** (Tin nhắn).
   - **Sender**: nhập brandname ngân hàng (vd `Vietcombank`).
   - (hoặc) **Message Contains**: `VND` / `So du`.
3. **Next** → thêm các action:
   1. **Get Text from Input** (lấy nội dung tin nhắn — biến *Shortcut Input*).
   2. **URL Encode** (Text → Encoded) trên văn bản đó.
   3. **Text**: `banktx://add?source=shortcuts&text=` + chèn kết quả URL Encode.
   4. **Open URLs** với chuỗi Text vừa dựng.
4. Tắt **Ask Before Running** → chọn **Run Immediately**.

> ⚠️ Kiểm chứng trên thiết bị: khả năng chạy **hoàn toàn không cần chạm tay**
> và khi máy đang khóa thay đổi theo phiên bản iOS. Xem `POC_REPORT.md` mục 4.

---

## Phương án 2 — THỦ CÔNG qua Share Sheet / sao chép (luôn chạy được)

Dùng khi ngân hàng chỉ gửi **push notification trong app** (iOS KHÔNG cho tự
động đọc loại này — xem báo cáo).

1. **Shortcuts** → **＋** tạo Shortcut mới, đặt tên "Đọc giao dịch".
2. Trong **i (Details)** → bật **Show in Share Sheet**, nhận **Text**.
3. Action:
   1. **URL Encode** (Shortcut Input).
   2. **Text**: `banktx://add?source=shortcuts&text=` + kết quả.
   3. **Open URLs**.
4. Khi nhận thông báo: mở app ngân hàng (hoặc Notification Center) → **sao
   chép** nội dung → **Share → Đọc giao dịch** (hoặc dán vào tab *Nhập thử*).

---

## Phương án 3 — Nhập thủ công trong app (nghiệm thu Parser, không cần Shortcut)

Mở app → tab **Nhập thử** → dán nội dung → **Phân tích** → **Đọc** → **Lưu**.
Đây là cơ chế kiểm thử Parser bắt buộc theo spec mục 7.

---

## Kiểm tra nhanh URL scheme

Dán vào Safari trên iPhone (sau khi cài app) để xác minh app mở & đọc:

```
banktx://add?source=manual&text=Vietcombank%20%2B50%2C000%2C000VND%20So%20du%20120%2C000%2C000VND%20ND%3A%20test
```
