# Shortcut iOS → Webhook `bank.phukiengioqua.com`

> Không thể đóng gói sẵn file `.shortcut` (định dạng nhị phân có ký số của
> Apple). Đây là recipe dựng tay, khớp **đúng contract backend** (đã test OK).
>
> 🔒 **Token KHÔNG để trong repo này.** Bạn tự nhập token vào Shortcut / app.
> Token hiện tại có dạng `Bearer <token>` (hỏi chủ server, có dấu `!` ở cuối).

Có 2 kiểu tích hợp. **Kiểu A** (Shortcut POST thẳng vào webhook) là đơn giản
nhất và đúng tài liệu backend — **khuyến nghị cho POC**.

---

## KIỂU A — Shortcut POST thẳng vào `/notify` (khuyến nghị)

Backend tự parse trường `text`, chống trùng theo `id` (hoặc theo nội dung nếu
bỏ trống `id`). App Flutter **không bắt buộc** cho kiểu này.

### Cấu hình action "Get Contents of URL" (Lấy nội dung của URL)

| Mục | Giá trị |
|---|---|
| URL | `https://bank.phukiengioqua.com/notify` |
| Method | `POST` |
| Headers | `Authorization` = `Bearer <token>` <br> `Content-Type` = `application/json` |
| Request Body | **JSON**, các khóa: |

Request Body (JSON):
- `title`  = (cố định) `Thông báo biến động số dư`  — hoặc tên ngân hàng
- `text`   = **nội dung thông báo** (biến *Shortcut Input* / tin nhắn)
- `package`= (tùy) mã app ngân hàng nếu biết, vd `com.vib.myvib2`
- `device` = (tùy) `iPhone` (tên máy)
- `id`, `posted_at`: **có thể bỏ trống** — server tự sinh `id` theo nội dung
  (chống trùng) và tự lấy giờ nhận.

> Chỉ cần `title` + `text` là đủ. Cứ đưa **nguyên văn** thông báo vào `text`.

### A1. TỰ ĐỘNG từ SMS biến động (nguồn iOS cho phép)

Dùng được **nếu ngân hàng gửi SMS brandname** (vd `Vietcombank`, `VIB`...).

1. Shortcuts → **Automation** → **＋** → **Create Personal Automation**.
2. Trigger **Message** → **Sender** = brandname NH (hoặc **Message Contains** `VND`).
3. Actions:
   1. Action **Get Contents of URL** cấu hình như bảng trên.
   2. Ở khóa `text`, chèn biến **Shortcut Input** (nội dung tin nhắn).
4. Tắt **Ask Before Running** → **Run Immediately**.

### A2. THỦ CÔNG qua Share Sheet / sao chép (luôn chạy)

Dùng khi ngân hàng chỉ gửi **push trong app** (iOS KHÔNG tự đọc được — xem
`../POC_REPORT.md` mục 2).

1. Shortcuts → **＋**, bật **Show in Share Sheet**, nhận **Text**.
2. Action **Get Contents of URL** như trên, `text` = **Shortcut Input**.
3. Khi có thông báo: mở app NH / Notification Center → **sao chép** nội dung →
   **Share → chạy Shortcut** (hoặc copy rồi chạy).

### Kiểm tra nhanh (phản hồi server)

- `200 {"ok":true,"parsed":true,"duplicate":false}` — nhận & tách OK, giao dịch mới
- `200 {"ok":true,"duplicate":true}` — trùng, bỏ qua
- `200 {"ok":true,"parsed":false}` — nhận được nhưng **chưa tách được số tiền**
  (thường do iOS chỉ đưa được tiêu đề chung chung vào Shortcut)
- `401 {"error":"unauthorized"}` — sai/thiếu token

---

## KIỂU B — Shortcut → app Flutter → (lưu + đọc + đẩy webhook)

Dùng khi muốn app lưu lịch sử SQLite, **đọc thành tiếng**, thống kê, rồi mới
đẩy lên backend. Shortcut mở app qua URL scheme:

```
banktx://add?source=shortcuts&text=<NỘI_DUNG_ĐÃ_URL_ENCODE>
```

App parse → lưu (chống trùng) → đọc TTS → (nếu bật) POST lên webhook theo
đúng schema trên. Cấu hình token trong app: tab **Cài đặt → webhook**, chọn
`Authorization: Bearer`, dán token. Recipe:
1. **URL Encode** (Shortcut Input) → 2. **Text** `banktx://add?source=shortcuts&text=` + kết quả → 3. **Open URLs**.

---

## Giới hạn iOS cốt lõi (chính tài liệu backend cũng ghi nhận)

Webhook chỉ **nhận và tách chữ**. Phần khó nằm ở chỗ **đưa được nội dung thông
báo vào Shortcut**: iOS **không** cho Shortcut tự đọc push notification của app
ngân hàng. Chỉ các nguồn sau là khả thi:
- **SMS** → automation Message (A1) — gần tự động.
- **Text được share/copy** (A2) — thủ công.
- **Nhập tay** trong app (tab Nhập thử).

Nếu NH của bạn **chỉ còn push trong app** → chỉ còn đường thủ công, hoặc dùng
**Android** (đọc được notification — xem `../POC_REPORT.md` mục 6b).
