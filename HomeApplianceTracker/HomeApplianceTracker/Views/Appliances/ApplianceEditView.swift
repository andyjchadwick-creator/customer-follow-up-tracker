import SwiftUI
import UIKit
import SwiftData
import PhotosUI

struct ApplianceEditView: View {
    enum Mode {
        case create
        case edit(Appliance)

        var isCreating: Bool {
            if case .create = self { return true }
            return false
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let mode: Mode

    @State private var name = ""
    @State private var category: ApplianceCategory = .other
    @State private var brand = ""
    @State private var modelNumber = ""
    @State private var serialNumber = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var hasPurchaseDate = false
    @State private var purchaseDate = Date()
    @State private var purchasePrice: Double?
    @State private var warrantyMonths = 12
    @State private var tracksWarranty = false
    @State private var photoData: Data?
    @State private var photoItem: PhotosPickerItem?

    /// Templates ticked in the "suggested maintenance" section. Only offered
    /// when creating, so an edit never silently duplicates tasks.
    @State private var selectedTemplateIDs: Set<String> = []
    @State private var hasSeededTemplateSelection = false
    @State private var hasLoaded = false

    private var suggestedTemplates: [MaintenanceTemplate] {
        MaintenanceTemplateLibrary.templates(for: category)
    }

    var body: some View {
        NavigationStack {
            Form {
                photoSection
                basicsSection
                purchaseSection
                if mode.isCreating { suggestionsSection }
                notesSection
            }
            .navigationTitle(mode.isCreating ? "New Appliance" : "Edit Appliance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .onAppear(perform: loadExistingValues)
            .onChange(of: category) { _, _ in
                guard mode.isCreating else { return }
                seedTemplateSelection(force: true)
            }
            .onChange(of: photoItem) { _, newItem in
                Task {
                    photoData = try? await newItem?.loadTransferable(type: Data.self)
                }
            }
        }
    }

    // MARK: - Sections

    private var photoSection: some View {
        Section {
            HStack(spacing: 16) {
                Group {
                    if let photoData, let image = UIImage(data: photoData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        category.tint.opacity(0.18)
                            .overlay {
                                Image(systemName: category.symbolName)
                                    .font(.title)
                                    .foregroundStyle(category.tint)
                            }
                    }
                }
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Text(photoData == nil ? "Add photo" : "Change photo")
                    }
                    if photoData != nil {
                        Button("Remove photo", role: .destructive) {
                            photoData = nil
                            photoItem = nil
                        }
                        .font(.caption)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var basicsSection: some View {
        Section("Appliance") {
            TextField("Name", text: $name)
                .textInputAutocapitalization(.words)

            Picker("Type", selection: $category) {
                ForEach(ApplianceCategory.allCases) { option in
                    Label(option.displayName, systemImage: option.symbolName)
                        .tag(option)
                }
            }

            TextField("Room or location", text: $location)
                .textInputAutocapitalization(.words)
            TextField("Brand", text: $brand)
                .textInputAutocapitalization(.words)
            TextField("Model number", text: $modelNumber)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            TextField("Serial number", text: $serialNumber)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
        }
    }

    private var purchaseSection: some View {
        Section {
            Toggle("Know the purchase date", isOn: $hasPurchaseDate.animation())
            if hasPurchaseDate {
                DatePicker("Purchased", selection: $purchaseDate, in: ...Date(), displayedComponents: .date)
                TextField("Purchase price", value: $purchasePrice, format: .number)
                    .keyboardType(.decimalPad)

                Toggle("Track warranty", isOn: $tracksWarranty.animation())
                if tracksWarranty {
                    Stepper(
                        "Warranty: \(warrantyMonths) month\(warrantyMonths == 1 ? "" : "s")",
                        value: $warrantyMonths,
                        in: 1...240
                    )
                    if let expiry = projectedWarrantyExpiry {
                        LabeledContent("Expires") {
                            Text(expiry, format: .dateTime.day().month(.abbreviated).year())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            Text("Purchase & warranty")
        } footer: {
            Text("A purchase date lets the app flag warranty expiry and appliances nearing the end of their typical service life.")
        }
    }

    private var suggestionsSection: some View {
        Section {
            ForEach(suggestedTemplates) { template in
                Button {
                    toggle(template)
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: selectedTemplateIDs.contains(template.id) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selectedTemplateIDs.contains(template.id) ? Color.accentColor : Color.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(template.title)
                                .foregroundStyle(.primary)
                            Text(template.intervalDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text("Suggested maintenance")
        } footer: {
            Text("Ticked items become recurring tasks. You can edit or remove any of them later.")
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            TextField("Filter sizes, installer contact, quirks…", text: $notes, axis: .vertical)
                .lineLimit(3...8)
        }
    }

    // MARK: - Derived

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var projectedWarrantyExpiry: Date? {
        guard tracksWarranty, hasPurchaseDate else { return nil }
        return Calendar.current.date(byAdding: .month, value: warrantyMonths, to: purchaseDate)
    }

    // MARK: - Actions

    private func toggle(_ template: MaintenanceTemplate) {
        if selectedTemplateIDs.contains(template.id) {
            selectedTemplateIDs.remove(template.id)
        } else {
            selectedTemplateIDs.insert(template.id)
        }
    }

    /// Ticks the templates marked as recommended for the current category.
    private func seedTemplateSelection(force: Bool) {
        guard force || !hasSeededTemplateSelection else { return }
        hasSeededTemplateSelection = true
        selectedTemplateIDs = Set(
            suggestedTemplates.filter(\.isRecommendedByDefault).map(\.id)
        )
    }

    private func loadExistingValues() {
        // Guard against re-running when the sheet re-appears.
        guard !hasLoaded else { return }
        hasLoaded = true

        guard case .edit(let appliance) = mode else {
            seedTemplateSelection(force: false)
            return
        }

        name = appliance.name
        category = appliance.category
        brand = appliance.brand
        modelNumber = appliance.modelNumber
        serialNumber = appliance.serialNumber
        location = appliance.location
        notes = appliance.notes
        photoData = appliance.photoData
        purchasePrice = appliance.purchasePrice
        if let date = appliance.purchaseDate {
            hasPurchaseDate = true
            purchaseDate = date
        }
        if appliance.warrantyMonths > 0 {
            tracksWarranty = true
            warrantyMonths = appliance.warrantyMonths
        }
    }

    private func save() {
        switch mode {
        case .create:
            let appliance = Appliance()
            apply(to: appliance)
            modelContext.insert(appliance)

            for template in suggestedTemplates where selectedTemplateIDs.contains(template.id) {
                let task = template.makeTask()
                task.appliance = appliance
                modelContext.insert(task)
            }

        case .edit(let appliance):
            apply(to: appliance)
        }
        dismiss()
    }

    private func apply(to appliance: Appliance) {
        appliance.name = trimmedName
        appliance.category = category
        appliance.brand = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        appliance.modelNumber = modelNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        appliance.serialNumber = serialNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        appliance.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        appliance.notes = notes
        appliance.photoData = photoData
        appliance.purchaseDate = hasPurchaseDate ? purchaseDate : nil
        appliance.purchasePrice = hasPurchaseDate ? purchasePrice : nil
        appliance.warrantyMonths = (hasPurchaseDate && tracksWarranty) ? warrantyMonths : 0
    }
}

#Preview("Create") {
    ApplianceEditView(mode: .create)
        .modelContainer(PreviewContainer.shared)
}
