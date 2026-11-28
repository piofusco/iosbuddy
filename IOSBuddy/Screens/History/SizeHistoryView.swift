import SwiftUI
import Charts

struct SizeHistoryView: View {
    let row: ServiceRowViewModel

    var body: some View {
        Group {
            if row.history.isEmpty {
                Text("No history yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            } else {
                Chart(row.history) { record in
                    AreaMark(
                        x: .value("Date", record.date),
                        y: .value("Size", record.bytes)
                    )
                    .foregroundStyle(.blue.gradient)

                    LineMark(
                        x: .value("Date", record.date),
                        y: .value("Size", record.bytes)
                    )
                    .foregroundStyle(.blue)
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let bytes = value.as(Int64.self) {
                                Text(ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file))
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                            .font(.caption2)
                    }
                }
                .frame(height: 100)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}

#if DEBUG
#Preview {
    let row = ServiceRowViewModel(
        service: PreviewCleanableService(
            name: "Simulator Cache",
            size: 4 * 1_024 * 1_024 * 1_024
        ),
        historyStore: PreviewSizeHistoryStore.growing
    )
    SizeHistoryView(row: row)
        .frame(width: 320)
}
#endif
