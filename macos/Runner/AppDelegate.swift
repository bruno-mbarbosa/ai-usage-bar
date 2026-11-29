import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  private var statusBarController: StatusBarController?
  private var statusBarChannel: StatusBarChannel?

  override func applicationDidFinishLaunching(_ notification: Notification) {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = .clear
    RegisterGeneratedPlugins(registry: flutterViewController)

    let controller = StatusBarController(contentViewController: flutterViewController)
    let channel = StatusBarChannel(
      binaryMessenger: flutterViewController.engine.binaryMessenger,
      statusBar: controller
    )
    controller.delegate = channel
    statusBarController = controller
    statusBarChannel = channel

    flutterViewController.engine.run(withEntrypoint: nil)
  }

  override func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    return .terminateNow
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
