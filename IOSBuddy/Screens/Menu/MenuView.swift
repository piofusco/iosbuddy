import SwiftUI

struct MenuView: View {
    @Environment(MenuViewModel.self) private var viewModel

    var body: some View {
        @Bindable var bindable = viewModel

        VStack(alignment: .leading, spacing: 0) {
            if viewModel.showLowDiskWarning {
                HStack(spacing: 6) {
                    Text("⚠️")
                    Text("Low disk space — consider clearing")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding(.vertical, 6)

                Divider()
            }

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
                if viewModel.isClearing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button("Clear All") {
                        Task { await viewModel.clearAll() }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.blue)
                    .font(.caption)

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
            }
            .padding()

            Divider()

            ForEach(viewModel.rows) { row in
                ServiceRowView(row: row)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Toggle("Launch at Login", isOn: Binding(
                    get: { viewModel.launchAtLoginEnabled },
                    set: { _ in viewModel.toggleLaunchAtLogin() }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                if let error = viewModel.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                HStack {
                    Text("Auto-clear")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("", selection: $bindable.autoClearSchedule) {
                        ForEach(AutoClearSchedule.allCases, id: \.self) { schedule in
                            Text(schedule.rawValue).tag(schedule)
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .controlSize(.small)
                    .frame(width: 80)
                }
            }
            .padding()

            Divider()

            Button("Quit IOSBuddy") {
                NSApplication.shared.terminate(nil)
            }
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
            .padding()
        }
        .frame(width: 300)
        .task {
            await NotificationService.requestAuthorization()
            viewModel.startAutoClearTimer()
            await viewModel.refreshAll()
        }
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
