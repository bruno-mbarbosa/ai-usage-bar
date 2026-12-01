import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var statusBarController: StatusBarController?
  private var statusBarChannel: StatusBarChannel?
  private var launchAtLoginChannel: LaunchAtLoginChannel?
  private var wakeObserver: NSObjectProtocol?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = .clear
    RegisterGeneratedPlugins(registry: flutterViewController)

    let card = CardPanelController(content: flutterViewController)
    card.delegate = self
    let controller = StatusBarController(card: card)
    let channel = StatusBarChannel(
      binaryMessenger: flutterViewController.engine.binaryMessenger,
      statusBar: controller
    )
    statusBarController = controller
    statusBarChannel = channel
    launchAtLoginChannel = LaunchAtLoginChannel(
      binaryMessenger: flutterViewController.engine.binaryMessenger,
      launchAtLogin: MainAppLaunchAtLogin()
    )
    observeSystemWake()

    flutterViewController.engine.run(withEntrypoint: nil)
  }

  override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply
  {
    return .terminateNow
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  private func observeSystemWake() {
    wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didWakeNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.statusBarChannel?.sendSystemDidWake()
    }
  }
}

extension AppDelegate: CardPanelControllerDelegate {
  func cardWillShow() {
    statusBarChannel?.sendPopoverWillShow()
  }

  func cardDidShow(in window: NSWindow) {
    mainFlutterWindow = window
    statusBarChannel?.sendPopoverDidShow()
  }

  func cardDidClose() {
    statusBarChannel?.sendPopoverDidClose()
  }
}
