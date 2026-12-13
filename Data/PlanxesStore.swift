import Foundation
import SwiftData

/// Erzeugt den Datencontainer und legt beim ersten Start den Wochenplan an.
enum PlanxesStore {
    /// Für Stellen ohne SwiftUI-Umgebung (z. B. Mitteilungs-Aktionen).
    @MainActor static var shared: ModelContainer?

    static func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let configuration: ModelConfiguration
        if let url {
            configuration = ModelConfiguration(schema: schema, url: url)
        } else {
            configuration = ModelConfiguration("Planxes", schema: schema, isStoredInMemoryOnly: inMemory)
        }
        let container = try ModelContainer(for: schema, migrationPlan: PlanxesMigrationPlan.self, configurations: configuration)
        try seedIfNeeded(ModelContext(container))
        return container
    }

    /// Legt den Standardplan nur an, wenn noch kein Plan existiert. Bestehende Daten werden nie überschrieben.
    static func seedIfNeeded(_ context: ModelContext) throws {
        let existing = try context.fetchCount(FetchDescriptor<PlanDay>())
        guard existing == 0 else { return }
        for daySpec in DefaultPlan.week {
            let day = PlanDay(weekday: daySpec.weekday, title: daySpec.title)
            context.insert(day)
            for (order, spec) in daySpec.items.enumerated() {
                let item = PlanItem(order: order, exerciseID: spec.exerciseID, displayName: spec.displayName,
                                    location: spec.location, sets: spec.sets, target: spec.target,
                                    isOptional: spec.isOptional, note: spec.note)
                item.day = day
                context.insert(item)
            }
        }
        try context.save()
    }
}
