import SwiftUI

@main
struct IOSBuddyApp: App {
    @State private var viewModel = MenuViewModel()

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environment(viewModel)
        } label: {
            HStack(spacing: 4) {
                ImageAsset.menuBarIcon.image
                if viewModel.totalBytes > 0 {
                    Text(viewModel.totalSize)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
