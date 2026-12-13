import Foundation

/// Nährwerte je 100 g (bzw. 100 ml). Richtwerte nach USDA FoodData Central (gemeinfrei);
/// werden in der App als Richtwert/Schätzung gekennzeichnet.
struct FoodItem: Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    /// Suchbegriffe (klein, DE + EN). Der Name zählt automatisch dazu.
    let aliases: [String]
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    /// Typische Portion in Gramm (für „1 Skyr“, „2 Eier“).
    let portion: Double
    let portionName: String

    func nutrients(grams: Double) -> Nutrients {
        let f = grams / 100
        return Nutrients(kcal: kcal * f, protein: protein * f, carbs: carbs * f, fat: fat * f)
    }
}

struct Nutrients: Equatable, Sendable {
    var kcal: Double
    var protein: Double
    var carbs: Double
    var fat: Double

    static let zero = Nutrients(kcal: 0, protein: 0, carbs: 0, fat: 0)

    static func + (a: Nutrients, b: Nutrients) -> Nutrients {
        Nutrients(kcal: a.kcal + b.kcal, protein: a.protein + b.protein, carbs: a.carbs + b.carbs, fat: a.fat + b.fat)
    }
}

enum FoodDatabase {
    private static func f(_ id: String, _ name: String, _ aliases: [String], _ kcal: Double, _ p: Double, _ c: Double, _ fat: Double,
                          portion: Double = 100, _ portionName: String = "Portion") -> FoodItem {
        FoodItem(id: id, name: name, aliases: aliases, kcal: kcal, protein: p, carbs: c, fat: fat, portion: portion, portionName: portionName)
    }

    static let all: [FoodItem] = [
        // Fleisch & Fisch (gegart)
        f("chicken_breast", "Hähnchenbrust", ["hähnchen", "hühnchen", "huhn", "chicken", "hähnchenbrustfilet", "hühnerbrust"], 165, 31, 0, 3.6, portion: 150, "Filet"),
        f("turkey_breast", "Putenbrust", ["pute", "truthahn", "turkey"], 135, 30, 0, 1.5, portion: 150, "Filet"),
        f("beef_mince", "Rinderhack", ["hackfleisch", "hack", "ground beef", "rinderhackfleisch"], 250, 26, 0, 15, portion: 125, "Portion"),
        f("beef_steak", "Rindersteak", ["steak", "rind", "beef"], 217, 26, 0, 12, portion: 200, "Steak"),
        f("salmon", "Lachs", ["salmon", "lachsfilet"], 206, 22, 0, 12, portion: 125, "Filet"),
        f("tuna_can", "Thunfisch (Dose, natur)", ["thunfisch", "tuna"], 116, 26, 0, 1, portion: 130, "Dose"),
        f("shrimp", "Garnelen", ["shrimps", "garnele", "prawns", "shrimp"], 99, 24, 0.2, 0.3, portion: 100, "Portion"),
        f("ham", "Kochschinken", ["schinken", "ham"], 120, 19, 1.5, 4, portion: 30, "Scheibe"),

        // Eier & Milchprodukte
        f("egg", "Ei", ["eier", "egg", "eggs", "spiegelei", "rührei"], 155, 13, 1.1, 11, portion: 60, "Ei"),
        f("skyr", "Skyr", ["skyr natur"], 63, 11, 4, 0.2, portion: 150, "Becher"),
        f("quark_low", "Magerquark", ["quark", "magerquark", "speisequark"], 67, 12, 4, 0.2, portion: 250, "Packung"),
        f("greek_yogurt", "Griechischer Joghurt 10 %", ["griechischer joghurt", "greek yogurt"], 133, 5.5, 4, 10, portion: 150, "Portion"),
        f("yogurt", "Naturjoghurt 3,5 %", ["joghurt", "yogurt", "jogurt"], 61, 3.5, 4.7, 3.3, portion: 150, "Becher"),
        f("cottage", "Hüttenkäse", ["körniger frischkäse", "cottage cheese", "hüttenkäse"], 98, 11, 3.4, 4.3, portion: 200, "Becher"),
        f("milk", "Milch 1,5 %", ["milch", "milk"], 47, 3.4, 4.8, 1.5, portion: 250, "Glas"),
        f("cheese", "Gouda", ["käse", "cheese", "gouda"], 356, 25, 0, 27, portion: 30, "Scheibe"),
        f("mozzarella", "Mozzarella", ["mozzarella"], 254, 18, 1, 20, portion: 125, "Kugel"),
        f("whey", "Whey-Protein (Pulver)", ["whey", "proteinpulver", "eiweißpulver", "protein shake", "proteinshake", "shake"], 390, 78, 8, 6, portion: 30, "Messlöffel"),

        // Kohlenhydrate
        f("rice", "Reis (gekocht)", ["reis", "rice", "basmati"], 130, 2.7, 28, 0.3, portion: 200, "Portion"),
        f("pasta", "Nudeln (gekocht)", ["nudeln", "pasta", "spaghetti", "penne"], 158, 5.8, 31, 0.9, portion: 250, "Portion"),
        f("potato", "Kartoffeln (gekocht)", ["kartoffel", "kartoffeln", "potato", "potatoes"], 87, 1.9, 20, 0.1, portion: 200, "Portion"),
        f("sweet_potato", "Süßkartoffel (gegart)", ["süßkartoffel", "sweet potato"], 90, 2, 21, 0.2, portion: 200, "Portion"),
        f("oats", "Haferflocken", ["hafer", "oats", "haferflocken", "porridge", "oatmeal"], 372, 13.5, 59, 7, portion: 60, "Portion"),
        f("bread_whole", "Vollkornbrot", ["brot", "bread", "vollkornbrot", "graubrot"], 247, 9, 41, 3.4, portion: 50, "Scheibe"),
        f("roll", "Brötchen", ["semmel", "brötchen", "roll", "bun"], 270, 9, 52, 2, portion: 60, "Brötchen"),
        f("toast", "Toastbrot", ["toast"], 265, 8, 49, 3.5, portion: 25, "Scheibe"),
        f("wrap", "Tortilla-Wrap", ["wrap", "tortilla"], 310, 8, 52, 7.5, portion: 60, "Wrap"),
        f("cornflakes", "Cornflakes", ["cornflakes", "müsli", "muesli", "cereal"], 370, 7.5, 84, 0.9, portion: 40, "Portion"),

        // Obst & Gemüse
        f("banana", "Banane", ["banane", "banana"], 89, 1.1, 23, 0.3, portion: 120, "Banane"),
        f("apple", "Apfel", ["apfel", "apple"], 52, 0.3, 14, 0.2, portion: 180, "Apfel"),
        f("berries", "Beeren", ["beeren", "heidelbeeren", "blaubeeren", "erdbeeren", "berries", "blueberries", "strawberries"], 50, 0.8, 11, 0.4, portion: 125, "Schale"),
        f("orange", "Orange", ["orange", "apfelsine"], 47, 0.9, 12, 0.1, portion: 150, "Orange"),
        f("broccoli", "Brokkoli", ["brokkoli", "broccoli"], 35, 2.4, 7, 0.4, portion: 150, "Portion"),
        f("salad", "Salat (gemischt)", ["salat", "salad", "blattsalat"], 17, 1.3, 3, 0.2, portion: 100, "Schale"),
        f("vegetables", "Gemüse (gemischt)", ["gemüse", "vegetables", "veggies", "paprika", "zucchini"], 35, 1.8, 6, 0.3, portion: 200, "Portion"),
        f("avocado", "Avocado", ["avocado"], 160, 2, 8.5, 15, portion: 140, "Avocado"),

        // Hülsenfrüchte, Nüsse, Fette
        f("lentils", "Linsen (gekocht)", ["linsen", "lentils"], 116, 9, 20, 0.4, portion: 200, "Portion"),
        f("chickpeas", "Kichererbsen (gekocht)", ["kichererbsen", "chickpeas", "hummus"], 164, 8.9, 27, 2.6, portion: 150, "Portion"),
        f("tofu", "Tofu", ["tofu"], 144, 15, 3, 8.7, portion: 200, "Packung"),
        f("almonds", "Mandeln", ["mandeln", "almonds", "nüsse", "nuts"], 579, 21, 22, 50, portion: 30, "Handvoll"),
        f("peanut_butter", "Erdnussbutter", ["erdnussbutter", "peanut butter", "erdnussmus"], 588, 25, 20, 50, portion: 20, "EL"),
        f("olive_oil", "Olivenöl", ["öl", "olivenöl", "olive oil", "oil"], 884, 0, 0, 100, portion: 10, "EL"),
        f("butter", "Butter", ["butter"], 717, 0.9, 0.1, 81, portion: 10, "Portion"),

        // Gerichte & Sonstiges (Schätzungen)
        f("pizza", "Pizza", ["pizza"], 266, 11, 33, 10, portion: 350, "Pizza"),
        f("burger", "Burger", ["burger", "hamburger", "cheeseburger"], 254, 13, 24, 12, portion: 220, "Burger"),
        f("doner", "Döner", ["döner", "doner", "kebab", "dürüm"], 215, 12, 20, 10, portion: 400, "Döner"),
        f("sushi", "Sushi", ["sushi", "maki"], 150, 6, 28, 1.5, portion: 250, "Portion"),
        f("fries", "Pommes", ["pommes", "fries", "french fries", "pommes frites"], 312, 3.4, 41, 15, portion: 150, "Portion"),
        f("protein_bar", "Proteinriegel", ["proteinriegel", "protein bar", "riegel"], 360, 33, 35, 12, portion: 60, "Riegel"),
        f("chocolate", "Schokolade", ["schokolade", "chocolate", "schoki"], 546, 6, 57, 31, portion: 25, "Stück"),
        f("rice_cake", "Reiswaffel", ["reiswaffel", "reiswaffeln", "rice cake"], 387, 8, 81, 2.8, portion: 9, "Waffel"),
        f("honey", "Honig", ["honig", "honey"], 304, 0.3, 82, 0, portion: 20, "TL"),
        f("juice", "Orangensaft", ["saft", "orangensaft", "juice"], 45, 0.7, 10, 0.2, portion: 250, "Glas"),
        f("cola", "Cola", ["cola", "coke", "softdrink"], 42, 0, 10.6, 0, portion: 330, "Dose"),
    ]

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func item(_ id: String) -> FoodItem? { byID[id] }

    /// Bestes Lebensmittel für einen Begriff: exakter Alias > Alias als Wort enthalten > Teilstring.
    static func match(_ term: String) -> FoodItem? {
        let query = normalize(term)
        guard !query.isEmpty else { return nil }
        var best: (FoodItem, Int)?
        for item in all {
            for alias in [normalize(item.name)] + item.aliases.map(normalize) {
                let score: Int
                if alias == query { score = 100 + alias.count }
                else if query.split(separator: " ").contains(where: { $0 == alias }) || alias.split(separator: " ").contains(where: { $0 == query }) { score = 60 + alias.count }
                else if query.contains(alias) && alias.count >= 3 { score = 30 + alias.count }
                else if alias.contains(query) && query.count >= 3 { score = 20 + query.count }
                else { continue }
                if score > (best?.1 ?? 0) { best = (item, score) }
            }
        }
        return best?.0
    }

    static func search(_ term: String, limit: Int = 8) -> [FoodItem] {
        let query = normalize(term)
        guard !query.isEmpty else { return Array(all.prefix(limit)) }
        return all.filter { item in
            ([item.name] + item.aliases).contains { normalize($0).contains(query) }
        }
        .prefix(limit)
        .map { $0 }
    }

    static func normalize(_ text: String) -> String {
        text.lowercased()
            .folding(options: [.diacriticInsensitive], locale: Locale(identifier: "de_DE"))
            .replacingOccurrences(of: "ß", with: "ss")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
