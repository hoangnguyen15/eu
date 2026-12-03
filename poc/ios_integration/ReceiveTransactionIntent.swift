import AppIntents

// ios/Runner/ReceiveTransactionIntent.swift   (iOS 16+)
//
// TÙY CHỌN NÂNG CAO — App Intent để Shortcut gọi "Bank Reader: Thêm giao dịch"
// như một action riêng (thay cho action "Open URLs"). Cách này cho trải nghiệm
// mượt hơn: người dùng thấy action mang tên app trong Shortcuts.
//
// Giới hạn: App Intent chạy trong tiến trình extension, KHÔNG dùng chung bộ nhớ
// với Flutter engine. Để đưa dữ liệu vào app, cách đơn giản & chắc chắn nhất
// vẫn là mở app qua URL scheme (openAppWhenRun + mở URL), hoặc ghi vào
// App Group (UserDefaults suite) rồi app đọc khi mở.
//
// POC khuyến nghị dùng URL scheme trực tiếp; App Intent dưới đây là bản mẫu.

@available(iOS 16.0, *)
struct ReceiveTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Thêm giao dịch (Bank Reader)"
    static var description = IntentDescription(
        "Gửi nội dung thông báo ngân hàng vào app Bank Notification Reader.")

    // Mở app khi chạy để Flutter xử lý và đọc thành tiếng.
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Nội dung thông báo")
    var text: String

    @Parameter(title: "Nguồn", default: "shortcuts")
    var source: String

    func perform() async throws -> some IntentResult {
        // Ghi vào App Group để Flutter đọc khi khởi động (cần bật App Groups
        // capability: group.com.example.bankreader).
        if let defaults = UserDefaults(suiteName: "group.com.example.bankreader") {
            var queue = defaults.stringArray(forKey: "pending_tx") ?? []
            queue.append(text)
            defaults.set(queue, forKey: "pending_tx")
        }
        return .result()
    }
}

@available(iOS 16.0, *)
struct BankReaderShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ReceiveTransactionIntent(),
            phrases: ["Thêm giao dịch vào \(.applicationName)"],
            shortTitle: "Thêm giao dịch",
            systemImageName: "creditcard")
    }
}
