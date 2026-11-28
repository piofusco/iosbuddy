import SwiftUI

struct MenuView: View {
    @Environment(MenuViewModel.self) private var viewModel
    @State private var showClearAllConfirmation = false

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

            if viewModel.isXcodeRunning {
                HStack(spacing: 6) {
                    Text("⚠")
                        .foregroundStyle(.orange)
                    Text("Xcode is open — clearing may cause issues")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding(.top, 5)
                Divider()
            }

            HStack {
                ImageAsset.menuBarIcon.image
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 1) {
                    Text("iOS Buddy")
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

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Launch at Login")
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { viewModel.launchAtLoginEnabled },
                        set: { _ in viewModel.toggleLaunchAtLogin() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }

                if let error = viewModel.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                HStack {
                    Text("Notifications")
                    Spacer()
                    Toggle("", isOn: $bindable.notificationsEnabled)
                        .toggleStyle(.switch)
                        .controlSize(.small)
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

                HStack {
                    Text("Warn below")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("", selection: $bindable.diskWarningThresholdGB) {
                        Text("5 GB").tag(5.0)
                        Text("10 GB").tag(10.0)
                        Text("20 GB").tag(20.0)
                        Text("50 GB").tag(50.0)
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .controlSize(.small)
                    .frame(width: 80)
                }
            }
            .padding(.top, 5)
            .padding(.horizontal)

            HStack {
                Button(viewModel.sortedBySize ? "By Name" : "By Size") {
                    viewModel.sortedBySize.toggle()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .padding()
                Spacer()
                if showClearAllConfirmation {
                    Spacer()
                    Button("Cancel") { showClearAllConfirmation = false }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .padding()
                    Button("Clear All") {
                        showClearAllConfirmation = false
                        Task { await viewModel.clearAll() }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundStyle(.red)
                    .padding()
                } else {
                    Button("Clear All") {
                        showClearAllConfirmation = true
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .padding()
                }
            }
            HStack {
                if viewModel.isClearing {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            Divider()

            VStack(alignment: .leading, spacing: 0) {
                ForEach(viewModel.displayRows) { row in
                    ServiceRowView(row: row, isXcodeRunning: viewModel.isXcodeRunning)
                    Divider()
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.showSimulators.toggle()
                    }
                } label: {
                    HStack {
                        Text("Simulators")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(viewModel.showSimulators ? "▾" : "▸")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)

                if viewModel.showSimulators {
                    SimulatorDeviceView()
                        .transition(.opacity)
                    Divider()
                }
            }
            Divider()

            Button("Quit IOSBuddy") {
                NSApplication.shared.terminate(nil)
            }
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
            .padding()
        }
        .frame(width: 320)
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
