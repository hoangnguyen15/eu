# Hướng dẫn cài trên iPhone (tiếng Việt)

Mục tiêu: để mỗi thông báo biến động số dư được **gửi về server**
`bank.phukiengioqua.com`. Không cần máy Mac, không cần cài app — chỉ dùng app
**Shortcuts** (tiếng Việt: **Phím tắt**) có sẵn trên iPhone.

> Token (mật khẩu) bạn tự giữ, **không** ghi vào file này. Khi hướng dẫn ghi
> `Bearer <token>` thì bạn gõ chữ `Bearer`, một dấu cách, rồi token của bạn
> (token kết thúc bằng `@!`).

---

## PHẦN 1 — Tạo Phím tắt gửi thủ công (làm phần này trước)

Phần này luôn chạy được, dùng để thử cho chắc.

1. Mở app **Phím tắt** (Shortcuts).
2. Vào tab **Phím tắt** (Shortcuts) ở dưới → bấm dấu **＋** góc trên bên phải.
3. Bấm **Thêm tác vụ** (Add Action).
4. Ở ô tìm kiếm, gõ: **Lấy nội dung của URL** (Get Contents of URL) → bấm chọn nó.
5. Bấm vào chữ **URL** màu xanh → gõ chính xác:
   ```
   https://bank.phukiengioqua.com/notify
   ```
6. Bấm **Hiện thêm** (Show More) ngay dưới tác vụ đó để mở phần nâng cao:
   - **Phương thức** (Method): chọn **POST**
   - **Tiêu đề** (Headers): bấm **Thêm tiêu đề mới** (Add new header) 2 lần, điền:
     - Khóa: `Authorization`  → Giá trị: `Bearer <token>`
     - Khóa: `Content-Type`   → Giá trị: `application/json`
   - **Phần thân yêu cầu** (Request Body): chọn **JSON** → bấm **Thêm trường mới**
     (Add new field) 2 lần:
     - Chọn kiểu **Văn bản** (Text): Khóa `title` → Giá trị: `Thông báo biến động số dư`
     - Chọn kiểu **Văn bản** (Text): Khóa `text` → bấm vào ô Giá trị → chọn biến
       **Đầu vào Phím tắt** (Shortcut Input)
7. Bấm **Thêm tác vụ** lần nữa → tìm **Hiện kết quả** (Show Result) → thêm vào
   (để xem server trả lời khi test).
8. Bấm mũi tên ▾ cạnh tên phím tắt trên cùng → **Đổi tên** thành `Gửi giao dịch`.
9. Mở phần cài đặt phím tắt (nút **ⓘ** hoặc mũi tên) → bật **Hiện trong
   Trang chia sẻ** (Show in Share Sheet) → kiểu nhận chọn **Văn bản** (Text).
10. Bấm **Xong** (Done).

### Cách dùng phần 1

1. Khi có thông báo giao dịch: mở tin nhắn hoặc app ngân hàng → **bôi chọn**
   nội dung thông báo → **Sao chép**.
2. Dán nội dung đó vào bất cứ đâu có nút **Chia sẻ** (Share) → chọn **Gửi giao dịch**.
3. Nếu thấy hiện `{"ok":true,"parsed":true,...}` là **thành công**.

Ý nghĩa kết quả server trả về:
- `{"ok":true,"parsed":true,"duplicate":false}` → nhận & tách được, giao dịch mới ✅
- `{"ok":true,"duplicate":true}` → trùng, đã bỏ qua
- `{"ok":true,"parsed":false}` → nhận được nhưng chưa tách ra số tiền (nội dung
  gửi lên quá chung chung)
- `{"error":"unauthorized"}` → sai token (kiểm tra lại dòng Authorization)

---

## PHẦN 2 — Tự động hóa từ SMS (nếu ngân hàng gửi SMS biến động)

Chỉ dùng được nếu ngân hàng **gửi SMS** báo biến động (brandname như
`Vietcombank`, `VIB`...). Nếu ngân hàng chỉ báo trong app thì **bỏ qua phần
này**, dùng Phần 1 thủ công.

1. Mở app **Phím tắt** → tab **Tự động hóa** (Automation) ở dưới.
2. Bấm **＋** → **Tạo tự động hóa cá nhân** (Create Personal Automation).
3. Kéo tìm và chọn **Tin nhắn** (Message):
   - **Người gửi** (Sender): gõ tên brandname ngân hàng, hoặc
   - **Tin nhắn chứa** (Message Contains): gõ `VND`
4. Bấm **Tiếp** (Next).
5. Bấm **Thêm tác vụ** → làm **giống hệt bước 4–6 ở Phần 1** (Lấy nội dung của
   URL, POST, 2 Headers, Body JSON với `title` và `text`).
   - Riêng ô `text`: chọn biến **Đầu vào Phím tắt** (Shortcut Input) — đây chính
     là nội dung tin nhắn.
6. Bấm **Tiếp** → **TẮT** mục **Hỏi trước khi chạy** (Ask Before Running) →
   chọn **Chạy ngay** (Run Immediately).
7. Bấm **Xong**.

Từ đó, mỗi khi có SMS biến động, iPhone tự gửi nội dung lên server.

> Lưu ý: tùy phiên bản iOS, tự động hóa có thể chạy ngầm hoàn toàn hoặc cần máy
> mở khóa. Hãy test bằng một SMS thật để xem máy bạn chạy thế nào.

---

## Giới hạn cần biết

iPhone **không cho** Phím tắt tự đọc thông báo đẩy (push notification) của app
ngân hàng. Vì vậy:
- Ngân hàng **gửi SMS** → tự động được (Phần 2).
- Ngân hàng **chỉ báo trong app** → chỉ làm thủ công được (Phần 1: copy → chia sẻ).
- Muốn **tự động bắt mọi thông báo app** thì phải dùng **điện thoại Android**
  (Android đọc được thông báo của app khác).
