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
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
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
