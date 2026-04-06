import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // 面板开关时调整窗口宽度，保持右边缘不动（向左展开/收缩）
    let resizeChannel = FlutterMethodChannel(
      name: "app.window/resize",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    resizeChannel.setMethodCallHandler { [weak self] call, result in
      guard let win = self, call.method == "adjustWidth",
            let delta = call.arguments as? Double else {
        result(FlutterMethodNotImplemented)
        return
      }
      // delta > 0：向左展宽（左边缘左移，右边缘不动）
      // delta < 0：向右收窄（左边缘右移，右边缘不动）
      let f = win.frame
      let minWidth: Double = 380
      let newWidth = max(f.size.width + delta, minWidth)
      let actualDelta = newWidth - f.size.width
      win.setFrame(
        NSRect(x: f.origin.x - actualDelta, y: f.origin.y,
               width: newWidth, height: f.size.height),
        display: true)
      result(nil)
    }

    let controlChannel = FlutterMethodChannel(
      name: "app.window/control",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    controlChannel.setMethodCallHandler { [weak self] call, result in
      guard let win = self else {
        result(FlutterError(code: "no_window", message: "window is nil", details: nil))
        return
      }

      switch call.method {
      case "getWindowRect":
        let frame = win.frame
        let top = frame.origin.y
        result([
          Double(frame.origin.x),
          Double(top),
          Double(frame.size.width),
          Double(frame.size.height)
        ])
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }
}
