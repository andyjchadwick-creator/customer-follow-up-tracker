import Foundation

/// Writes a plain-text backup of the library so the data is never trapped in
/// the app. JSON keeps every field; CSV is for dropping into a spreadsheet.
enum ExportService {
    // MARK: - Transfer objects

    private struct Payload: Encodable {
        let exportedAt: Date
        let appliances: [ApplianceDTO]
    }

    private struct ApplianceDTO: Encodable {
        let name: String
        let category: String
        let brand: String
        let modelNumber: String
        let serialNumber: String
        let location: String
        let purchaseDate: Date?
        let purchasePrice: Double?
        let warrantyMonths: Int
        let warrantyExpiration: Date?
        let notes: String
        let tasks: [TaskDTO]
        let serviceRecords: [RecordDTO]
    }

    private struct TaskDTO: Encodable {
        let title: String
        let details: String
        let interval: String
        let nextDueDate: Date
        let lastCompletedDate: Date?
        let isPaused: Bool
        let partNumber: String
        let estimatedCost: Double?
    }

    private struct RecordDTO: Encodable {
        let date: Date
        let kind: String
        let summary: String
        let details: String
        let cost: Double
        let provider: String
    }

    // MARK: - JSON

    static func jsonData(for appliances: [Appliance]) throws -> Data {
        let payload = Payload(
            exportedAt: Date(),
            appliances: appliances.map { appliance in
                ApplianceDTO(
                    name: appliance.displayName,
                    category: appliance.category.displayName,
                    brand: appliance.brand,
                    modelNumber: appliance.modelNumber,
                    serialNumber: appliance.serialNumber,
                    location: appliance.location,
                    purchaseDate: appliance.purchaseDate,
                    purchasePrice: appliance.purchasePrice,
                    warrantyMonths: appliance.warrantyMonths,
                    warrantyExpiration: appliance.warrantyExpiration,
                    notes: appliance.notes,
                    tasks: appliance.tasks
                        .sorted { $0.nextDueDate < $1.nextDueDate }
                        .map {
                            TaskDTO(
                                title: $0.title,
                                details: $0.details,
                                interval: $0.intervalDescription,
                                nextDueDate: $0.nextDueDate,
                                lastCompletedDate: $0.lastCompletedDate,
                                isPaused: $0.isPaused,
                                partNumber: $0.partNumber,
                                estimatedCost: $0.estimatedCost
                            )
                        },
                    serviceRecords: appliance.sortedServiceRecords.map {
                        RecordDTO(
                            date: $0.date,
                            kind: $0.kind.displayName,
                            summary: $0.displaySummary,
                            details: $0.details,
                            cost: $0.cost,
                            provider: $0.provider
                        )
                    }
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    // MARK: - CSV

    static func serviceHistoryCSV(for appliances: [Appliance]) -> String {
        var rows = ["Date,Appliance,Location,Type,Summary,Provider,Cost,Notes"]
        let records = appliances
            .flatMap { appliance in appliance.serviceRecords.map { (appliance, $0) } }
            .sorted { $0.1.date > $1.1.date }

        for (appliance, record) in records {
            rows.append(
                [
                    ISO8601DateFormatter.dateOnly.string(from: record.date),
                    appliance.displayName,
                    appliance.locationOrUnassigned,
                    record.kind.displayName,
                    record.displaySummary,
                    record.providerLabel,
                    String(format: "%.2f", record.cost),
                    record.details,
                ]
                .map(escapeCSVField)
                .joined(separator: ",")
            )
        }
        return rows.joined(separator: "\n")
    }

    private static func escapeCSVField(_ value: String) -> String {
        let cleaned = value.replacingOccurrences(of: "\n", with: " ")
        guard cleaned.contains(",") || cleaned.contains("\"") else { return cleaned }
        return "\"\(cleaned.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    // MARK: - Files

    /// Writes the export to a temporary file and returns its URL, ready to
    /// hand to `ShareLink`.
    static func writeTemporaryFile(named fileName: String, contents: Data) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try contents.write(to: url, options: .atomic)
        return url
    }
}

private extension ISO8601DateFormatter {
    static let dateOnly: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter
    }()
}
