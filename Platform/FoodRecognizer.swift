import Foundation
import UIKit
import Vision

/// Foto-Erkennung von Essen – offline auf dem iPhone (Apple Vision, keine Cloud, keine Kosten).
/// Erkennt die Art des Gerichts; Menge und Details ergänzt der Nutzer.
enum FoodRecognizer {
    struct Result: Sendable {
        /// Treffer in der Lebensmittel-Datenbank, beste zuerst.
        var matches: [(item: FoodItem, confidence: Float)]
        /// Rohbegriffe von Vision (zur Anzeige, auch ohne Datenbank-Treffer).
        var labels: [String]
    }

    static func recognize(_ image: UIImage) async -> Result {
        guard let cgImage = normalized(image)?.cgImage else { return Result(matches: [], labels: []) }
        let request = ClassifyImageRequest()
        let observations = (try? await request.perform(on: cgImage)) ?? []
        let relevant = observations.filter { $0.confidence > 0.03 }.sorted { $0.confidence > $1.confidence }

        var matches: [(item: FoodItem, confidence: Float)] = []
        for observation in relevant {
            let term = observation.identifier.replacingOccurrences(of: "_", with: " ")
            guard let item = FoodDatabase.match(term), !matches.contains(where: { $0.item.id == item.id }) else { continue }
            matches.append((item, observation.confidence))
            if matches.count == 5 { break }
        }
        let labels = relevant.prefix(6).map { $0.identifier.replacingOccurrences(of: "_", with: " ") }
        return Result(matches: matches, labels: labels)
    }

    /// Dreht das Bild aufrecht und verkleinert es (schneller, weniger Speicher).
    private static func normalized(_ image: UIImage, maxSide: CGFloat = 1024) -> UIImage? {
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

/// Produktdaten per Barcode aus Open Food Facts (freie Datenbank, ODbL). Braucht Internet.
enum OpenFoodFacts {
    struct Product: Sendable, Equatable {
        var name: String
        var kcal: Double?
        var protein: Double?
        var carbs: Double?
        var fat: Double?
        var servingGrams: Double?
    }

    enum Failure: Error, Equatable {
        case invalidCode, notFound, network
    }

    static func product(barcode: String) async throws(Failure) -> Product {
        let code = barcode.filter(\.isNumber)
        guard (8...14).contains(code.count) else { throw .invalidCode }
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=product_name,product_name_de,brands,nutriments,serving_quantity") else {
            throw .invalidCode
        }
        var request = URLRequest(url: url, timeoutInterval: 12)
        request.setValue("Planxes/0.3 (iOS)", forHTTPHeaderField: "User-Agent")
        let data: Data
        do {
            (data, _) = try await URLSession.shared.data(for: request)
        } catch {
            throw .network
        }
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            (json["status"] as? Int) == 1,
            let product = json["product"] as? [String: Any]
        else { throw .notFound }
        let nutriments = product["nutriments"] as? [String: Any] ?? [:]
        func number(_ key: String) -> Double? {
            if let value = nutriments[key] as? Double { return value }
            if let value = nutriments[key] as? Int { return Double(value) }
            if let value = nutriments[key] as? String { return Double(value) }
            return nil
        }
        let name = [product["product_name_de"], product["product_name"]]
            .compactMap { $0 as? String }
            .first { !$0.isEmpty } ?? "Produkt \(code)"
        let brand = (product["brands"] as? String)?.split(separator: ",").first.map(String.init)
        let serving = (product["serving_quantity"] as? Double) ?? (product["serving_quantity"] as? String).flatMap(Double.init)
        return Product(name: brand.map { "\(name) (\($0))" } ?? name,
                       kcal: number("energy-kcal_100g"), protein: number("proteins_100g"),
                       carbs: number("carbohydrates_100g"), fat: number("fat_100g"), servingGrams: serving)
    }
}
