import SwiftUI

struct SimulatorDeviceView: View {
    @Environment(MenuViewModel.self) private var viewModel
    @State private var expandedRuntimes: Set<String> = []

    private var grouped: [(runtime: String, devices: [SimulatorDevice])] {
        let dict = Dictionary(grouping: viewModel.simulatorDevices, by: \.runtimeDisplayName)
        return dict.map { (runtime: $0.key, devices: $0.value) }
            .sorted { $0.runtime > $1.runtime }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.isLoadingSimulators {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else if let error = viewModel.simulatorError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
            } else if grouped.isEmpty {
                Text("No simulators found.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
            } else {
                ForEach(grouped, id: \.runtime) { group in
                    RuntimeSection(
                        runtime: group.runtime,
                        devices: group.devices,
                        isExpanded: expandedRuntimes.contains(group.runtime),
                        onToggle: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if expandedRuntimes.contains(group.runtime) {
                                    expandedRuntimes.remove(group.runtime)
                                } else {
                                    expandedRuntimes.insert(group.runtime)
                                }
                            }
                        }
                    )
                }
            }
        }
        .task { await viewModel.refreshSimulators() }
    }
}

private struct RuntimeSection: View {
    let runtime: String
    let devices: [SimulatorDevice]
    let isExpanded: Bool
    let onToggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onToggle) {
                HStack {
                    Text(isExpanded ? "▾" : "▸")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .frame(width: 12)
                    Text(runtime)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(devices.count)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
            .buttonStyle(.plain)

            if isExpanded {
                ForEach(devices) { device in
                    DeviceRow(device: device)
                }
            }
        }
    }
}

private struct DeviceRow: View {
    @Environment(MenuViewModel.self) private var viewModel
    let device: SimulatorDevice
    @State private var showDeleteConfirmation = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(device.name)
                    .font(.caption)
                Text(device.isBooted ? "Booted" : "Shutdown")
                    .font(.caption2)
                    .foregroundStyle(device.isBooted ? .green : .blue)
            }
            .padding(.leading, 20)
            Spacer()
            if showDeleteConfirmation {
                Button("Cancel") { showDeleteConfirmation = false }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button("Delete") {
                    showDeleteConfirmation = false
                    viewModel.deleteSimulatorTapped(device)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .foregroundStyle(.red)
            } else {
                if device.dataPathSize > 0 {
                    Text(ByteCountFormatter.string(fromByteCount: device.dataPathSize, countStyle: .file))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Button {
                    showDeleteConfirmation = true
                } label: {
                    ImageAsset.trash.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 12, height: 12)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(device.isBooted)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
}

#if DEBUG
#Preview {
    let viewModel = MenuViewModel(
        services: [],
        simulatorService: PreviewSimulatorDeviceService()
    )
    SimulatorDeviceView()
        .environment(viewModel)
        .frame(width: 320)
}
#endif
