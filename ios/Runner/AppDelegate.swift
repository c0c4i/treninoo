import UIKit
import Flutter
import PassKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplicationLaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      registerWallet(on: controller)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // "Add to Wallet" sheet for the passes sent by lib/utils/apple_wallet.dart.
  private func registerWallet(on controller: FlutterViewController) {
    FlutterMethodChannel(name: "treninoo/wallet", binaryMessenger: controller.binaryMessenger)
      .setMethodCallHandler { call, result in
        guard call.method == "addPasses",
              let list = call.arguments as? [FlutterStandardTypedData] else {
          return result(FlutterMethodNotImplemented)
        }
        do {
          let passes = try list.map { item -> PKPass in
            var error: NSError?
            let pass = PKPass(data: item.data, error: &error)
            if let error { throw error }
            return pass
          }
          guard PKAddPassesViewController.canAddPasses() else {
            return result(FlutterError(code: "unavailable", message: nil, details: nil))
          }
          let sheet = PKAddPassesViewController(passes: passes)
          (controller.presentedViewController ?? controller).present(sheet, animated: true)
          result(nil)
        } catch {
          result(FlutterError(code: "invalid-pass", message: error.localizedDescription, details: nil))
        }
      }
  }
}
