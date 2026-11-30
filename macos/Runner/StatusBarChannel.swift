import FlutterMacOS

final class StatusBarChannel {
  private static let channelName = "ai_usage_bar/status_bar"
  private static let invalidArgumentsCode = "invalid-arguments"

  private enum Method {
    static let setTitle = "setTitle"
    static let setPopoverHeight = "setPopoverHeight"
    static let closePopover = "closePopover"
    static let quit = "quit"
    static let popoverWillShow = "popoverWillShow"
    static let popoverDidShow = "popoverDidShow"
    static let popoverDidClose = "popoverDidClose"
    static let systemDidWake = "systemDidWake"
  }

  private enum Argument {
    static let title = "title"
    static let height = "height"
  }

  private let channel: FlutterMethodChannel
  private let statusBar: StatusBar

  init(binaryMessenger: FlutterBinaryMessenger, statusBar: StatusBar) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: binaryMessenger)
    self.statusBar = statusBar
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  func sendPopoverWillShow() {
    channel.invokeMethod(Method.popoverWillShow, arguments: nil)
  }

  func sendPopoverDidShow() {
    channel.invokeMethod(Method.popoverDidShow, arguments: nil)
  }

  func sendPopoverDidClose() {
    channel.invokeMethod(Method.popoverDidClose, arguments: nil)
  }

  func sendSystemDidWake() {
    channel.invokeMethod(Method.systemDidWake, arguments: nil)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case Method.setTitle:
      setTitle(arguments: call.arguments, result: result)
    case Method.setPopoverHeight:
      setPopoverHeight(arguments: call.arguments, result: result)
    case Method.closePopover:
      statusBar.closePopover()
      result(nil)
    case Method.quit:
      result(nil)
      statusBar.quit()
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func setTitle(arguments: Any?, result: FlutterResult) {
    guard let title = (arguments as? [String: Any])?[Argument.title] as? String else {
      result(Self.invalidArguments("setTitle expects a String 'title'"))
      return
    }
    statusBar.setTitle(title)
    result(nil)
  }

  private func setPopoverHeight(arguments: Any?, result: FlutterResult) {
    guard let height = (arguments as? [String: Any])?[Argument.height] as? Double,
      height.isFinite, height > 0
    else {
      result(Self.invalidArguments("setPopoverHeight expects a positive Double 'height'"))
      return
    }
    statusBar.setPopoverHeight(CGFloat(height))
    result(nil)
  }

  private static func invalidArguments(_ message: String) -> FlutterError {
    return FlutterError(code: invalidArgumentsCode, message: message, details: nil)
  }
}
