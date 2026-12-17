import AudioToolbox
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let nativeChannelName = "com.example.aplikasilaporan/native_notifications"
  private let fileExportChannelName = "com.example.aplikasilaporan/file_export"
  private var nativeNotifChannel: FlutterMethodChannel?
  private var pendingLaporanId: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // [MODIFIKASI] Channel native iOS untuk menyimpan file export dan membuka UIActivityViewController
  private func registerFileExportChannel(engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: fileExportChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "saveAndShareFile" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let rawName = args["file_name"] as? String,
        let typedData = args["bytes"] as? FlutterStandardTypedData
      else {
        result(
          FlutterError(
            code: "INVALID_ARGS",
            message: "Nama file atau data export iOS tidak valid.",
            details: nil
          )
        )
        return
      }
      let share = (args["share"] as? Bool) ?? true
      self?.handleSaveAndShareFile(
        fileName: rawName,
        data: typedData.data,
        share: share,
        result: result
      )
    }
  }

  private func handleSaveAndShareFile(
    fileName: String,
    data: Data,
    share: Bool,
    result: @escaping FlutterResult
  ) {
    let cleanName = fileName
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: "/", with: "_")
    let safeName = cleanName.isEmpty ? "laporan_export.bin" : cleanName
    let tempUrl = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)

    do {
      try data.write(to: tempUrl, options: .atomic)
    } catch {
      result(
        FlutterError(
          code: "EXPORT_FAILED",
          message: "Gagal menulis file export iOS: \(error.localizedDescription)",
          details: nil
        )
      )
      return
    }

    DispatchQueue.main.async { [weak self] in
      if share, let presenter = self?.topMostViewController() {
        let activityVC = UIActivityViewController(
          activityItems: [tempUrl],
          applicationActivities: nil
        )
        if let popover = activityVC.popoverPresentationController {
          popover.sourceView = presenter.view
          popover.sourceRect = CGRect(
            x: presenter.view.bounds.midX,
            y: presenter.view.bounds.midY,
            width: 0,
            height: 0
          )
          popover.permittedArrowDirections = []
        }
        presenter.present(activityVC, animated: true, completion: nil)
      }
      result("Dokumen iOS (\(safeName))")
    }
  }

  private func topMostViewController() -> UIViewController? {
    let keyWindowRoot = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first(where: { $0.isKeyWindow })?
      .rootViewController ?? self.window?.rootViewController

    var topController = keyWindowRoot
    while let presented = topController?.presentedViewController {
      topController = presented
    }
    return topController
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerFileExportChannel(engineBridge: engineBridge)

    let channel = FlutterMethodChannel(
      name: nativeChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    nativeNotifChannel = channel

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      switch call.method {
      case "ensureChannel":
        result(true)
      case "isPermissionGranted":
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          let granted = settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional
          DispatchQueue.main.async {
            result(granted)
          }
        }
      case "requestPermission":
        UNUserNotificationCenter.current().requestAuthorization(
          options: [.alert, .sound, .badge]
        ) { granted, _ in
          DispatchQueue.main.async {
            if granted {
              UIApplication.shared.registerForRemoteNotifications()
            }
            result(granted)
          }
        }
      case "showNotification":
        let args = call.arguments as? [String: Any]
        let notifId = (args?["id"] as? NSNumber)?.stringValue
          ?? String(Int(Date().timeIntervalSince1970 * 1000))
        let title = (args?["title"] as? String) ?? "Lapor Permata"
        let body = (args?["body"] as? String) ?? ""
        let idLaporan = (args?["id_laporan"] as? String) ?? ""

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        if !idLaporan.isEmpty {
          content.userInfo = ["id_laporan": idLaporan]
        }

        let request = UNNotificationRequest(
          identifier: "lapor_permata_\(notifId)",
          content: content,
          trigger: nil
        )
        UNUserNotificationCenter.current().add(request) { _ in
          DispatchQueue.main.async {
            result(true)
          }
        }
      case "playNotificationSound":
        AudioServicesPlaySystemSound(1007)
        result(true)
      case "getInitialNotificationTap":
        let tapped = self.pendingLaporanId
        self.pendingLaporanId = nil
        result(tapped)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let userInfo = response.notification.request.content.userInfo
    if let idLaporan = userInfo["id_laporan"] as? String, !idLaporan.isEmpty {
      if let channel = nativeNotifChannel {
        pendingLaporanId = nil
        channel.invokeMethod("onNotificationTap", arguments: idLaporan)
      } else {
        pendingLaporanId = idLaporan
      }
    }

    if userInfo["gcm.message_id"] != nil {
      super.userNotificationCenter(
        center,
        didReceive: response,
        withCompletionHandler: completionHandler
      )
    } else {
      completionHandler()
    }
  }
}
