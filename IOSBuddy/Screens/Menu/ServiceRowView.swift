import SwiftUI

struct ServiceRowView: View {
    let row: ServiceRowViewModel
    let isXcodeRunning: Bool
    @State private var isExpanded = false
    @State private var showClearConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(row.name)
                            .foregroundStyle(.primary)
                        if isXcodeRunning {
                            Text("⚠")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                    if let clearedAt = row.lastClearedAt {
                        Text("Cleared \(clearedAt.formatted(.relative(presentation: .named)))")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                Spacer()
                if row.isClearing {
                    ProgressView()
                        .controlSize(.small)
                } else if showClearConfirmation {
                    Button("Cancel") { showClearConfirmation = false }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("Clear") {
                        showClearConfirmation = false
                        Task { await row.clear() }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundStyle(.red)
                } else {
                    Text(row.formattedSize)
                        .fontWeight(.medium)
                        .monospacedDigit()

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        ImageAsset.history.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .animation(.easeInOut(duration: 0.2), value: isExpanded)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)

                    Button {
                        showClearConfirmation = true
                    } label: {
                        ImageAsset.trash.image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            if let error = row.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
                    .padding(.bottom, 6)
            }

            if isExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    if row.supportsProjectBreakdown {
                        DerivedDataProjectsSection(row: row)
                    } else {
                        SizeHistoryView(row: row)
                    }

                    Divider()
                        .padding(.horizontal)

                    Toggle("Include in Clear All", isOn: Binding(
                        get: { row.isIncludedInClearAll },
                        set: { row.isIncludedInClearAll = $0 }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
                }
                .transition(.opacity)
            }
        }
    }
}

struct DerivedDataProjectsSection: View {
    let row: ServiceRowViewModel
    @State private var projectToDelete: DerivedDataProject?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if row.isLoadingProjects {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else if let projects = row.derivedDataProjects, !projects.isEmpty {
                ForEach(projects.prefix(5)) { project in
                    HStack {
                        if projectToDelete?.id == project.id {
                            Button("Cancel") { projectToDelete = nil }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            Button("Delete") {
                                projectToDelete = nil
                                Task { await row.clearProject(project) }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .foregroundStyle(.red)
                        } else {
                            Text(project.name)
                                .font(.caption)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(ByteCountFormatter.string(fromByteCount: project.size, countStyle: .file))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                            Button {
                                projectToDelete = project
                            } label: {
                                ImageAsset.trash.image
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 12, height: 12)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 3)
                }
            } else if row.derivedDataProjects != nil {
                Text("No projects found.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
            }
        }
        .task { await row.refreshProjects() }
    }
}

#if DEBUG
#Preview("Default") {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Derived Data",
            size: 1_024 * 1_024 * 512
        )
    )
    ServiceRowView(row: row, isXcodeRunning: false)
        .frame(width: 300)
}

#Preview("Clearing") {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Derived Data",
            size: 0
        )
    )
    ServiceRowView(row: row, isXcodeRunning: false)
        .frame(width: 300)
        .task { row.isClearing = true }
}

#Preview("Error") {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Derived Data",
            size: 0
        )
    )
    ServiceRowView(row: row, isXcodeRunning: false)
        .frame(width: 300)
        .task { row.error = "Permission denied" }
}

#Preview("Xcode Running") {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Derived Data",
            size: 1_024 * 1_024 * 512
        )
    )
    ServiceRowView(row: row, isXcodeRunning: true)
        .frame(width: 300)
}
#endif
