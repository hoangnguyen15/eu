import Flutter
import UIKit

// ios/Runner/AppDelegate.swift
//
// Với plugin app_links, URL scheme "banktx://" được xử lý TỰ ĐỘNG khi dùng
// FlutterAppDelegate chuẩn (plugin swizzle application(_:open:options:)).
// File này chỉ là cấu hình chuẩn — không cần thêm code bắt URL thủ công.
//
// Nếu KHÔNG dùng app_links và muốn tự xử lý, bỏ comment đoạn override bên dưới
// và gửi URL sang Flutter qua MethodChannel.

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /*
  // --- Tùy chọn: xử lý URL thủ công (không dùng app_links) ---
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    if url.scheme == "banktx" {
      let controller = window?.rootViewController as! FlutterViewController
      let channel = FlutterMethodChannel(
        name: "bankreader/intake", binaryMessenger: controller.binaryMessenger)
      channel.invokeMethod("onUrl", arguments: url.absoluteString)
      return true
    }
    return super.application(app, open: url, options: options)
  }
  */
}
