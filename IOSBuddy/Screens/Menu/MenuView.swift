import SwiftUI

struct MenuView: View {
    @Environment(MenuViewModel.self) private var viewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                ImageAsset.menuBarIcon.image
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("IOSBuddy")
                        .font(.headline)
                    Text("\(viewModel.totalSize) recoverable")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task { await viewModel.refreshAll() }
                } label: {
                    ImageAsset.refresh.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            ForEach(viewModel.rows) { row in
                ServiceRowView(row: row)
            }

            Button("Quit IOSBuddy") {
                NSApplication.shared.terminate(nil)
            }
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
            .padding()
        }
        .frame(width: 300)
        .task { await viewModel.refreshAll() }
    }
}

#if DEBUG
#Preview {
    let services: [any CleanableService] = [
        PreviewCleanableService(name: "Derived Data", size: 1_024 * 1_024 * 750),
        PreviewCleanableService(name: "Device Support", size: 1_024 * 1_024 * 1_024 * 2),
        PreviewCleanableService(name: "Simulator Cache", size: 1_024 * 1_024 * 200),
        PreviewCleanableService(name: "Build Cache", size: 1_024 * 1_024 * 512)
    ]
    let viewModel = MenuViewModel(services: services)
    return MenuView()
        .environment(viewModel)
}
#endif
