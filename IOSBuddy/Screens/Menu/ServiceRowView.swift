import SwiftUI

struct ServiceRowView: View {
    let row: ServiceRowViewModel
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.name)
                        .foregroundStyle(.primary)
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
                } else {
                    Text(row.formattedSize)
                        .fontWeight(.medium)
                        .monospacedDigit()
                }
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
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)

                Button {
                    Task { await row.clear() }
                } label: {
                    ImageAsset.trash.image
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.plain)
                .disabled(row.isClearing)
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
                SizeHistoryView(row: row)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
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
    ServiceRowView(row: row)
        .frame(width: 300)
}

#Preview("Clearing") {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Derived Data",
            size: 0
        )
    )
    ServiceRowView(row: row)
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
    ServiceRowView(row: row)
        .frame(width: 300)
        .task { row.error = "Permission denied" }
}
#endif
