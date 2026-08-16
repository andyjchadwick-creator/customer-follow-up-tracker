import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    let symbolName: String
    var tint: Color = .accentColor
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: symbolName)
                    .font(.caption)
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(tint)

            Text(value)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)
                .contentTransition(.numericText())

            if let caption {
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

#Preview {
    HStack {
        StatCard(title: "Overdue", value: "3", symbolName: "exclamationmark.triangle.fill", tint: .red)
        StatCard(title: "Appliances", value: "12", symbolName: "square.grid.2x2.fill", caption: "4 rooms")
    }
    .padding()
}
