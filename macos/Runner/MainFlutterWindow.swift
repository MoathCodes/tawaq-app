import Cocoa
import FlutterMacOS
import LaunchAtLogin

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    DesktopInstance.shared.acquireOrActivate()
    DesktopActivation.shared.window = self
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    FlutterMethodChannel(
      name: "launch_at_startup", binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    .setMethodCallHandler { (_ call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "launchAtStartupIsEnabled":
        result(LaunchAtLogin.isEnabled)
      case "launchAtStartupSetEnabled":
        if let arguments = call.arguments as? [String: Any] {
          LaunchAtLogin.isEnabled = arguments["setEnabledValue"] as! Bool
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    FlutterMethodChannel(
      name: "tawaq/single_instance",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      switch call.method {
      case "activate":
        DesktopActivation.shared.activate()
        result(nil)
      case "completeBootstrap":
        guard let args = call.arguments as? [String: Any],
              let launchHidden = args["launchHidden"] as? Bool else {
          result(FlutterError(code: "INVALID_ARGUMENT",
                              message: "launchHidden must be a bool", details: nil))
          return
        }
        DesktopActivation.shared.completeBootstrap(launchHidden: launchHidden)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    FlutterMethodChannel(
      name: "tawaq/app_icon",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    ).setMethodCallHandler { call, result in
      guard call.method == "show" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let picture = call.arguments as? FlutterStandardTypedData else {
        // Back to the icon of the app bundle.
        NSApp.applicationIconImage = nil
        result(nil)
        return
      }
      guard let image = NSImage(data: picture.data) else {
        result(FlutterError(code: "ICON_LOAD_FAILED",
                            message: "Could not read the app icon", details: nil))
        return
      }
      // The Dock expects a tile of 824 in a picture of 1024. This one fills 93%.
      NSApp.applicationIconImage = NSImage(
        size: NSSize(width: 512, height: 512), flipped: false
      ) { frame in
        let edge = frame.width * (1 - 824.0 / 1024.0 / 0.93) / 2
        image.draw(in: frame.insetBy(dx: edge, dy: edge))
        return true
      }
      result(nil)
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
