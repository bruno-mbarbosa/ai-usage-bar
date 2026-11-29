import FlutterMacOS

final class LaunchAtLoginChannel {
  private static let channelName = "ai_usage_bar/launch_at_login"
  private static let invalidArgumentsCode = "invalid-arguments"
  private static let unsupportedCode = "unsupported"
  private static let failedCode = "failed"

  private enum Method {
    static let getStatus = "getStatus"
    static let setEnabled = "setEnabled"
    static let openLoginItemsSettings = "openLoginItemsSettings"
  }

  private enum Argument {
    static let enabled = "enabled"
  }

  private enum StatusKey {
    static let supported = "supported"
    static let enabled = "enabled"
    static let requiresApproval = "requiresApproval"
  }

  private let channel: FlutterMethodChannel
  private let launchAtLogin: LaunchAtLogin

  init(binaryMessenger: FlutterBinaryMessenger, launchAtLogin: LaunchAtLogin) {
    channel = FlutterMethodChannel(name: Self.channelName, binaryMessenger: binaryMessenger)
    self.launchAtLogin = launchAtLogin
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case Method.getStatus:
      result(Self.encode(launchAtLogin.status))
    case Method.setEnabled:
      setEnabled(arguments: call.arguments, result: result)
    case Method.openLoginItemsSettings:
      openLoginItemsSettings(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func setEnabled(arguments: Any?, result: FlutterResult) {
    guard let enabled = (arguments as? [String: Any])?[Argument.enabled] as? Bool else {
      result(
        FlutterError(
          code: Self.invalidArgumentsCode,
          message: "setEnabled expects a Bool 'enabled'",
          details: nil
        )
      )
      return
    }
    do {
      try launchAtLogin.setEnabled(enabled)
      result(Self.encode(launchAtLogin.status))
    } catch {
      result(Self.flutterError(from: error))
    }
  }

  private func openLoginItemsSettings(result: FlutterResult) {
    do {
      try launchAtLogin.openLoginItemsSettings()
      result(nil)
    } catch {
      result(Self.flutterError(from: error))
    }
  }

  private static func encode(_ status: LaunchAtLoginStatus) -> [String: Bool] {
    return [
      StatusKey.supported: status.isSupported,
      StatusKey.enabled: status.isEnabled,
      StatusKey.requiresApproval: status.requiresApproval,
    ]
  }

  private static func flutterError(from error: Error) -> FlutterError {
    let code = error is LaunchAtLoginError ? unsupportedCode : failedCode
    return FlutterError(code: code, message: error.localizedDescription, details: nil)
  }
}
