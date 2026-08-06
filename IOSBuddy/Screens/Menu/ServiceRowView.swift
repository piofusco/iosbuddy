import SwiftUI

struct ServiceRowView: View {
    let row: ServiceRowViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(row.name)
                    .foregroundStyle(.secondary)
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

            if let error = row.error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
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
