import SwiftUI

struct MenuView: View {
    @Environment(MenuViewModel.self) private var viewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image(systemName: "hammer.fill")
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
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            ForEach(viewModel.rows) { row in
                ServiceRowView(row: row)
                Divider()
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
