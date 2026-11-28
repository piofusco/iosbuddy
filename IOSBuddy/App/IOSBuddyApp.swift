import AppKit
import SwiftUI

@main
struct IOSBuddyApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environment(appDelegate.viewModel)
        } label: {
            HStack(spacing: 4) {
                ImageAsset.menuBarIcon.image
                if appDelegate.viewModel.totalBytes > 0 {
                    Text(appDelegate.viewModel.totalSize)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

/// Owns the view model so launch work (auto-clear, first measurement) runs when the app starts,
/// not when the menu is first opened.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = MenuViewModel()
    private var wakeObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !Self.isRunningTests else { return }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.viewModel.checkAutoClear()
            }
        }
        Task { await viewModel.start() }
    }

    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
