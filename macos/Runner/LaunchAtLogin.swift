import Foundation
import ServiceManagement

struct LaunchAtLoginStatus {
  let isSupported: Bool
  let isEnabled: Bool
  let requiresApproval: Bool

  static let unsupported = LaunchAtLoginStatus(
    isSupported: false,
    isEnabled: false,
    requiresApproval: false
  )
}

enum LaunchAtLoginError: LocalizedError {
  case unsupported

  var errorDescription: String? {
    switch self {
    case .unsupported:
      return "Open at login needs macOS 13 or later."
    }
  }
}

protocol LaunchAtLogin: AnyObject {
  var status: LaunchAtLoginStatus { get }
  func setEnabled(_ enabled: Bool) throws
  func openLoginItemsSettings() throws
}

final class MainAppLaunchAtLogin: LaunchAtLogin {
  var status: LaunchAtLoginStatus {
    guard #available(macOS 13.0, *) else { return .unsupported }
    return Self.status(of: SMAppService.mainApp.status)
  }

  func setEnabled(_ enabled: Bool) throws {
    guard #available(macOS 13.0, *) else { throw LaunchAtLoginError.unsupported }
    if enabled {
      try Self.register(SMAppService.mainApp)
      return
    }
    try Self.unregister(SMAppService.mainApp)
  }

  func openLoginItemsSettings() throws {
    guard #available(macOS 13.0, *) else { throw LaunchAtLoginError.unsupported }
    SMAppService.openSystemSettingsLoginItems()
  }

  @available(macOS 13.0, *)
  private static func register(_ service: SMAppService) throws {
    guard service.status != .enabled else { return }
    do {
      try service.register()
    } catch {
      guard service.status == .requiresApproval else { throw error }
    }
  }

  @available(macOS 13.0, *)
  private static func unregister(_ service: SMAppService) throws {
    guard service.status == .enabled || service.status == .requiresApproval else { return }
    try service.unregister()
  }

  @available(macOS 13.0, *)
  private static func status(of serviceStatus: SMAppService.Status) -> LaunchAtLoginStatus {
    return LaunchAtLoginStatus(
      isSupported: true,
      isEnabled: serviceStatus == .enabled,
      requiresApproval: serviceStatus == .requiresApproval
    )
  }
}
