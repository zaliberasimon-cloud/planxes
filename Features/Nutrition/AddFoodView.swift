import PhotosUI
import SwiftData
import SwiftUI
import UIKit
import VisionKit

/// Ein Eintrag, der vor dem Speichern noch angepasst werden kann.
struct DraftFood: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var grams: Double
    /// Werte je 100 g; `nil` = unbekannt (nicht erkannt).
    var per100: Nutrients?
    var estimate: Bool

    var nutrients: Nutrients? {
        per100.map { Nutrients(kcal: $0.kcal * grams / 100, protein: $0.protein * grams / 100,
                               carbs: $0.carbs * grams / 100, fat: $0.fat * grams / 100) }
    }

    init(item: FoodItem, grams: Double, estimate: Bool) {
        name = item.name
        self.grams = grams
        per100 = Nutrients(kcal: item.kcal, protein: item.protein, carbs: item.carbs, fat: item.fat)
        self.estimate = estimate
    }

    init(name: String, grams: Double, per100: Nutrients?, estimate: Bool) {
        self.name = name
        self.grams = grams
        self.per100 = per100
        self.estimate = estimate
    }
}

struct AddFoodView: View {
    let day: Date
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var mode: Mode = .text
    @State private var drafts: [DraftFood] = []

    enum Mode: Hashable { case text, photo, barcode, manual }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScreenHeader(title: "Essen erfassen", titleInset: 96) {
                    Button("Abbrechen") { dismiss() }.foregroundStyle(PX.textSecondary)
                } trailing: {
                    Button("Sichern") { save() }
                        .fontWeight(.semibold).foregroundStyle(PX.green)
                        .disabled(!drafts.contains { $0.nutrients != nil })
                        .accessibilityIdentifier("food.save")
                }
                PXSegmented(selection: $mode, options: [(.text, "Text"), (.photo, "Foto"), (.barcode, "Barcode"), (.manual, "Manuell")])

                switch mode {
                case .text: TextFoodInput(drafts: $drafts)
                case .photo: PhotoFoodInput(drafts: $drafts)
                case .barcode: BarcodeFoodInput(drafts: $drafts)
                case .manual: ManualFoodInput(drafts: $drafts)
                }

                if !drafts.isEmpty { draftList }
            }
            .padding(18)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(PXBackground())
        .onChange(of: mode) { drafts.removeAll() }
    }

    private var total: Nutrients { drafts.compactMap(\.nutrients).reduce(.zero, +) }

    private var draftList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Wird gespeichert").font(.system(size: 16, weight: .semibold)).foregroundStyle(PX.textPrimary)
                Spacer()
                Text("\(Int(total.protein)) g Protein · \(Int(total.kcal)) kcal")
                    .font(PXFont.number(13, .medium)).foregroundStyle(PX.mint)
            }
            ForEach($drafts) { $draft in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        TextField("Name", text: $draft.name).font(.system(size: 15, weight: .medium)).foregroundStyle(PX.textPrimary)
                        if draft.estimate { EstimateBadge() }
                        Button { drafts.removeAll { $0.id == draft.id } } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(PX.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Entfernen")
                    }
                    HStack(spacing: 10) {
                        NumberField(value: Binding<Double?>(get: { draft.grams }, set: { draft.grams = $0 ?? 0 }), unit: "g", integer: true)
                            .frame(width: 110)
                        if let n = draft.nutrients {
                            Text("P \(Int(n.protein)) · KH \(Int(n.carbs)) · F \(Int(n.fat)) · \(Int(n.kcal)) kcal")
                                .font(.system(size: 12)).foregroundStyle(PX.textSecondary)
                                .lineLimit(1).minimumScaleFactor(0.8)
                        } else {
                            Label("nicht erkannt – unter „Manuell“ eintragen", systemImage: "questionmark.circle")
                                .font(.system(size: 12)).foregroundStyle(PX.cherryText)
                        }
                    }
                }
                .padding(.vertical, 6)
                .overlay(alignment: .top) { Rectangle().fill(PX.stroke).frame(height: 0.75) }
            }
        }
        .pxCard()
    }

    private func save() {
        let date = NutritionDate.entryDate(for: day)
        let source: String = switch mode {
        case .text: "text"
        case .photo: "photo"
        case .barcode: "barcode"
        case .manual: "manual"
        }
        for draft in drafts {
            guard let n = draft.nutrients else { continue }
            context.insert(FoodLog(date: date, name: draft.name, proteinG: n.protein, kcal: n.kcal, isEstimate: draft.estimate,
                                   carbsG: n.carbs, fatG: n.fat, grams: draft.grams, source: source))
        }
        try? context.save()
        dismiss()
    }
}

// MARK: - Text

struct TextFoodInput: View {
    @Binding var drafts: [DraftFood]
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Beschreibe, was du gegessen hast").font(.system(size: 14, weight: .semibold)).foregroundStyle(PX.textPrimary)
            TextField("z. B. 200 g Hähnchen, Reis und Brokkoli, 1 Skyr", text: $text, axis: .vertical)
                .lineLimit(2...6)
                .padding(12)
                .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityIdentifier("food.text")
            Text("Mengen in g, ml, EL, TL, Stück oder Scheiben. Ohne Menge nehme ich eine typische Portion (als Schätzung markiert). Alles offline.")
                .font(.system(size: 12)).foregroundStyle(PX.textTertiary)
        }
        .pxCard()
        .onChange(of: text) { _, newValue in
            drafts = FoodTextParser.parse(newValue).map { parsed -> DraftFood in
                if let item = parsed.item {
                    var draft = DraftFood(item: item, grams: parsed.grams, estimate: parsed.assumedPortion)
                    draft.name = item.name
                    return draft
                }
                return DraftFood(name: parsed.text, grams: 0, per100: nil, estimate: true)
            }
        }
    }
}

// MARK: - Foto

struct PhotoFoodInput: View {
    @Binding var drafts: [DraftFood]
    @State private var image: UIImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var result: FoodRecognizer.Result?
    @State private var analyzing = false
    @State private var details = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    PXSecondaryButton(title: "Foto aufnehmen", systemImage: "camera") { showCamera = true }
                }
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Label("Aus Fotos", systemImage: "photo")
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(PX.textPrimary)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(PX.elevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            if let image {
                Image(uiImage: image)
                    .resizable().scaledToFill()
                    .frame(height: 180).frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if analyzing {
                ProgressView("Erkenne Essen …").tint(PX.mint).foregroundStyle(PX.textSecondary)
            } else if let result {
                if result.matches.isEmpty {
                    Text("Kein bekanntes Gericht erkannt\(result.labels.isEmpty ? "" : " (gesehen: \(result.labels.prefix(3).joined(separator: ", ")))"). Beschreibe es unten.")
                        .font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                } else {
                    Text("Erkannt – antippen zum Übernehmen:").font(.system(size: 13)).foregroundStyle(PX.textSecondary)
                    FlowChips(items: result.matches.map { FlowChips.Chip(id: $0.item.id, label: "\($0.item.name) \(Int($0.confidence * 100)) %") }) { id in
                        if let item = FoodDatabase.item(id) {
                            drafts.append(DraftFood(item: item, grams: item.portion, estimate: true))
                        }
                    }
                }
            }
            if image != nil {
                TextField("Details für mehr Genauigkeit, z. B. „250 g Nudeln mit 150 g Hähnchen“", text: $details, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(12)
                    .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .onSubmit(applyDetails)
                PXSecondaryButton(title: "Details übernehmen", systemImage: "text.badge.checkmark", action: applyDetails)
            }
            Text("Die Erkennung läuft offline auf deinem iPhone und erkennt die Art des Essens. Mengen sind Schätzungen – mit Details wird es genauer.")
                .font(.system(size: 12)).foregroundStyle(PX.textTertiary)
        }
        .pxCard()
        .sheet(isPresented: $showCamera) {
            CameraPicker { picked in
                image = picked
                Task { await analyze(picked) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let picked = UIImage(data: data) {
                    image = picked
                    await analyze(picked)
                }
            }
        }
    }

    private func analyze(_ picked: UIImage) async {
        analyzing = true
        result = await FoodRecognizer.recognize(picked)
        analyzing = false
        if let best = result?.matches.first, drafts.isEmpty {
            drafts.append(DraftFood(item: best.item, grams: best.item.portion, estimate: true))
        }
    }

    /// Details ersetzen die Schätzung durch die beschriebenen Mengen.
    private func applyDetails() {
        let parsed = FoodTextParser.parse(details).filter { $0.item != nil }
        guard !parsed.isEmpty else { return }
        drafts = parsed.compactMap { p in p.item.map { DraftFood(item: $0, grams: p.grams, estimate: p.assumedPortion) } }
    }
}

struct FlowChips: View {
    let items: [Chip]

    struct Chip: Identifiable {
        let id: String
        let label: String
    }
    let onTap: (String) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(items) { item in
                Button { onTap(item.id) } label: {
                    Text(item.label)
                        .font(.system(size: 13, weight: .medium)).foregroundStyle(PX.textPrimary)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .background(PX.segment.opacity(0.6), in: Capsule())
                }
                .buttonStyle(PXPressStyle())
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    @MainActor
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPick(image) }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}

// MARK: - Barcode

struct BarcodeFoodInput: View {
    @Binding var drafts: [DraftFood]
    @State private var scanning = false
    @State private var manualCode = ""
    @State private var status: String?
    @State private var loading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if DataScannerViewController.isSupported {
                PXSecondaryButton(title: "Barcode scannen", systemImage: "barcode.viewfinder") { scanning = true }
            }
            HStack {
                TextField("oder Nummer eingeben", text: $manualCode)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                PXSecondaryButton(title: "Suchen") { Task { await lookup(manualCode) } }
            }
            if loading { ProgressView().tint(PX.mint) }
            if let status { Text(status).font(.system(size: 13)).foregroundStyle(PX.textSecondary) }
            Text("Produktdaten aus Open Food Facts (freie Datenbank). Braucht Internet; gesendet wird nur die Barcode-Nummer.")
                .font(.system(size: 12)).foregroundStyle(PX.textTertiary)
        }
        .pxCard()
        .sheet(isPresented: $scanning) {
            BarcodeScanner { code in
                scanning = false
                Task { await lookup(code) }
            }
            .ignoresSafeArea()
        }
    }

    private func lookup(_ code: String) async {
        loading = true
        status = nil
        defer { loading = false }
        do throws(OpenFoodFacts.Failure) {
            let product = try await OpenFoodFacts.product(barcode: code)
            guard let protein = product.protein, let kcal = product.kcal else {
                status = "„\(product.name)“ gefunden, aber ohne Nährwerte. Bitte manuell eintragen."
                return
            }
            let per100 = Nutrients(kcal: kcal, protein: protein, carbs: product.carbs ?? 0, fat: product.fat ?? 0)
            drafts = [DraftFood(name: product.name, grams: product.servingGrams ?? 100, per100: per100, estimate: false)]
            status = "Gefunden. Menge anpassen und sichern."
        } catch {
            status = switch error {
            case .invalidCode: "Ungültige Nummer (8–14 Ziffern)."
            case .notFound: "Produkt nicht in Open Food Facts gefunden."
            case .network: "Keine Internetverbindung."
            }
        }
    }
}

struct BarcodeScanner: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.barcode()], qualityLevel: .balanced,
                                                isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {
        if !controller.isScanning { try? controller.startScanning() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(onCode: onCode) }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onCode: (String) -> Void
        private var done = false
        init(onCode: @escaping (String) -> Void) { self.onCode = onCode }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            guard !done else { return }
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue {
                    done = true
                    scanner.stopScanning()
                    onCode(value)
                    return
                }
            }
        }
    }
}

// MARK: - Manuell

struct ManualFoodInput: View {
    @Binding var drafts: [DraftFood]
    @State private var name = ""
    @State private var protein: Double?
    @State private var carbs: Double?
    @State private var fat: Double?
    @State private var kcal: Double?
    @State private var estimate = false
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Lebensmittel suchen …", text: $query)
                .padding(12)
                .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            if !query.isEmpty {
                ForEach(FoodDatabase.search(query, limit: 5)) { item in
                    Button {
                        drafts.append(DraftFood(item: item, grams: item.portion, estimate: false))
                        query = ""
                    } label: {
                        HStack {
                            Text(item.name).foregroundStyle(PX.textPrimary)
                            Spacer()
                            Text("\(Int(item.protein)) g P / 100 g").font(.system(size: 12)).foregroundStyle(PX.textTertiary)
                            Image(systemName: "plus.circle").foregroundStyle(PX.green)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            Rectangle().fill(PX.stroke).frame(height: 0.75)
            Text("Oder eigene Werte (gesamt):").font(.system(size: 13)).foregroundStyle(PX.textSecondary)
            TextField("Name", text: $name)
                .padding(12)
                .background(PX.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack(spacing: 8) {
                NumberField(value: $protein, unit: "g P")
                NumberField(value: $carbs, unit: "g KH")
            }
            HStack(spacing: 8) {
                NumberField(value: $fat, unit: "g F")
                NumberField(value: $kcal, unit: "kcal", integer: true)
            }
            Toggle("Werte sind geschätzt", isOn: $estimate).tint(PX.ice)
            PXSecondaryButton(title: "Übernehmen", systemImage: "plus") {
                let total = Nutrients(kcal: kcal ?? ((protein ?? 0) * 4 + (carbs ?? 0) * 4 + (fat ?? 0) * 9),
                                      protein: protein ?? 0, carbs: carbs ?? 0, fat: fat ?? 0)
                // Gesamtwerte als „100 g“-Portion ablegen, damit die Mengenlogik gleich bleibt.
                drafts.append(DraftFood(name: name.isEmpty ? "Eigener Eintrag" : name, grams: 100, per100: total, estimate: estimate))
                name = ""; protein = nil; carbs = nil; fat = nil; kcal = nil
            }
            .disabled(protein == nil && kcal == nil)
        }
        .pxCard()
    }
}
