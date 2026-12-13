import Foundation
import SwiftData
import Testing
@testable import Planxes

/// Sichert ab, dass Daten aus Version 0.2 (Schema V1) beim Update erhalten bleiben.
@MainActor
struct MigrationTests {
    @Test func v1StoreOpensAsV2WithoutDataLoss() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "migration-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }

        do {
            let schema = Schema(versionedSchema: SchemaV1.self)
            let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: url))
            let context = container.mainContext
            context.insert(SchemaV1.FoodLog(date: .now, name: "Skyr", proteinG: 20, kcal: 120, isEstimate: false))
            context.insert(SchemaV1.BodyMetric(date: .now, weightKg: 72.5))
            context.insert(SchemaV1.PlanDay(weekday: 1, title: "Montag"))
            try context.save()
        }

        let migrated = try PlanxesStore.makeContainer(url: url)
        let context = migrated.mainContext
        let food = try #require(try context.fetch(FetchDescriptor<FoodLog>()).first)
        #expect(food.name == "Skyr")
        #expect(food.proteinG == 20)
        #expect(food.carbsG == nil)
        #expect(try context.fetch(FetchDescriptor<BodyMetric>()).first?.weightKg == 72.5)
        // Plan existierte schon → kein zweites Anlegen
        #expect(try context.fetchCount(FetchDescriptor<PlanDay>()) == 1)

        context.insert(Supplement(name: "Kreatin", dose: "5 g", times: [480]))
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<Supplement>()) == 1)
    }
}
