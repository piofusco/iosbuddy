import SwiftUI

struct MenuView: View {
    @Environment(MenuViewModel.self) private var viewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "hammer.fill")
                    .foregroundStyle(.secondary)
                Text("IOSBuddy")
                    .font(.headline)
                Spacer()
                Button {
                    Task { await viewModel.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isClearing)
            }

            Divider()

            HStack {
                Text("Derived Data")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(viewModel.derivedDataSize)
                    .fontWeight(.medium)
                    .monospacedDigit()
            }

            if let lastCleared = viewModel.lastClearedAt {
                Text("Last cleared \(lastCleared.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let error = viewModel.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Button {
                Task { await viewModel.clear() }
            } label: {
                HStack {
                    if viewModel.isClearing {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text(viewModel.isClearing ? "Clearing..." : "Clear Derived Data")
                }
                .frame(maxWidth: .infinity)
            }
            .disabled(viewModel.isClearing)
            .buttonStyle(.borderedProminent)

            Divider()

            Button("Quit IOSBuddy") {
                NSApplication.shared.terminate(nil)
            }
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
        }
        .padding()
        .frame(width: 260)
        .task { await viewModel.refresh() }
    }
}
