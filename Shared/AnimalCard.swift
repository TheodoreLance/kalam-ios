import Foundation
import SwiftUI

enum AnimalCardRarity: String, CaseIterable, Identifiable, Codable {
    case common = "common"
    case rare = "rare"
    case legendary = "legendary"
    case ultraLegendary = "ultraLegendary"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .common: return "Common"
        case .rare: return "Rare"
        case .legendary: return "Legendary"
        case .ultraLegendary: return "Ultra Legendary"
        }
    }

    var shortLabel: String {
        switch self {
        case .common: return "COMMON"
        case .rare: return "RARE"
        case .legendary: return "LEGENDARY"
        case .ultraLegendary: return "ULTRA LEGENDARY"
        }
    }

    var dropRateLabel: String {
        switch self {
        case .common: return "78%"
        case .rare: return "16%"
        case .legendary: return "5%"
        case .ultraLegendary: return "1%"
        }
    }

    var borderColor: Color {
        switch self {
        case .common: return Color(red: 0.72, green: 0.64, blue: 0.50)
        case .rare: return Color(red: 0.16, green: 0.62, blue: 0.80)
        case .legendary: return Color(red: 0.94, green: 0.72, blue: 0.18)
        case .ultraLegendary: return Color(red: 0.88, green: 0.42, blue: 0.96)
        }
    }

    var cardGradient: LinearGradient {
        switch self {
        case .common:
            return LinearGradient(
                colors: [Color(red: 0.25, green: 0.23, blue: 0.20), Color(red: 0.15, green: 0.14, blue: 0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .rare:
            return LinearGradient(
                colors: [Color(red: 0.08, green: 0.28, blue: 0.42), Color(red: 0.05, green: 0.14, blue: 0.26)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .legendary:
            return LinearGradient(
                colors: [Color(red: 0.42, green: 0.28, blue: 0.06), Color(red: 0.20, green: 0.12, blue: 0.04)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .ultraLegendary:
            return LinearGradient(
                colors: [Color(red: 0.30, green: 0.10, blue: 0.46), Color(red: 0.10, green: 0.18, blue: 0.44), Color(red: 0.36, green: 0.14, blue: 0.28)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var artBackdropGradient: LinearGradient {
        switch self {
        case .common:
            return LinearGradient(
                colors: [Color(red: 0.96, green: 0.93, blue: 0.86), Color(red: 0.88, green: 0.82, blue: 0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .rare:
            return LinearGradient(
                colors: [Color(red: 0.78, green: 0.94, blue: 0.98), Color(red: 0.46, green: 0.78, blue: 0.90)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .legendary:
            return LinearGradient(
                colors: [Color(red: 1.00, green: 0.92, blue: 0.66), Color(red: 0.92, green: 0.66, blue: 0.22)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .ultraLegendary:
            return LinearGradient(
                colors: [Color(red: 0.94, green: 0.78, blue: 1.00), Color(red: 0.62, green: 0.84, blue: 1.00), Color(red: 1.00, green: 0.86, blue: 0.62)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct AnimalCard: Identifiable, Hashable {
    let id: String
    let cardNumber: Int
    let franco: String
    let pronunciation: String
    let arabicScript: String
    let englishName: String
    let rarity: AnimalCardRarity
    let emojiFallback: String
    let assetName: String
    let weightInTier: Int
    let cultureNote: String

    var formattedNumber: String {
        String(format: "#%02d/%02d", cardNumber, AnimalCardCatalog.all.count)
    }
}

struct OwnedAnimalCardState: Codable, Hashable {
    var count: Int = 0
    var hasFoil: Bool = false
    var foilCount: Int = 0

    /// 1..3 stars based on duplicate pulls
    var starLevel: Int {
        min(3, max(1, count))
    }
}

struct AnimalPackPullResult: Identifiable {
    let id = UUID()
    let card: AnimalCard
    let isFoil: Bool
    let isNewCard: Bool
    let isNewFoil: Bool
    let xpRefunded: Int
    let updatedState: OwnedAnimalCardState
}

enum AnimalCardStore {
    static let packCostXP = 1000
    static let maxStarRefundXP = 200
    static let foilChance = 0.10 // 10% independent Foil roll

    static let collectionKey = "kalam.animals.collectionJSON"
    static let equippedMascotKey = "kalam.animals.equippedMascotID"
    static let packsOpenedKey = "kalam.animals.packsOpened"

    static func loadCollection() -> [String: OwnedAnimalCardState] {
        guard let raw = AppGroup.sharedDefaults.string(forKey: collectionKey),
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: OwnedAnimalCardState].self, from: data) else {
            return [:]
        }
        return decoded
    }

    static func saveCollection(_ map: [String: OwnedAnimalCardState]) {
        if let data = try? JSONEncoder().encode(map),
           let raw = String(data: data, encoding: .utf8) {
            AppGroup.sharedDefaults.set(raw, forKey: collectionKey)
        }
    }

    static var equippedMascot: AnimalCard? {
        guard let id = AppGroup.sharedDefaults.string(forKey: equippedMascotKey) else { return nil }
        return AnimalCardCatalog.all.first(where: { $0.id == id })
    }

    /// Pure RNG 1-card pack roll (no pity system):
    /// 78% Common (Cat & Dog 3x weighted), 16% Rare, 5% Legendary, 1% Ultra Legendary, plus independent 10% Foil roll.
    static func rollSingleCard() -> (card: AnimalCard, isFoil: Bool) {
        let roll = Int.random(in: 1...100)
        let tier: AnimalCardRarity
        switch roll {
        case 1:
            tier = .ultraLegendary // 1%
        case 2...6:
            tier = .legendary      // 5%
        case 7...22:
            tier = .rare           // 16%
        default:
            tier = .common         // 78%
        }

        let pool = AnimalCardCatalog.all.filter { $0.rarity == tier }
        let totalWeight = pool.reduce(0) { $0 + max(1, $1.weightInTier) }
        var pick = Int.random(in: 0..<max(1, totalWeight))
        var chosen = pool[0]
        for candidate in pool {
            let w = max(1, candidate.weightInTier)
            if pick < w {
                chosen = candidate
                break
            }
            pick -= w
        }

        let isFoil = Double.random(in: 0..<1) < foilChance
        return (chosen, isFoil)
    }
}

enum AnimalCardCatalog {
    static let all: [AnimalCard] = [
        // MARK: Common (10 cards — Cat & Dog have 3x weight so they are the most common!)
        AnimalCard(id: "cat", cardNumber: 1, franco: "2otta", pronunciation: "OT-tah", arabicScript: "قطة", englishName: "Cat", rarity: .common, emojiFallback: "🐱", assetName: "Animal-cat", weightInTier: 3, cultureNote: "Cats rule Cairo streets! Calling someone '2otta' is also a cute Egyptian nickname."),
        AnimalCard(id: "dog", cardNumber: 2, franco: "Kalb", pronunciation: "kalb", arabicScript: "كلب", englishName: "Dog", rarity: .common, emojiFallback: "🐶", assetName: "Animal-dog", weightInTier: 3, cultureNote: "Loyal companion everywhere in Egypt. Plural is 'Kelab' (keh-LAHB)."),
        AnimalCard(id: "bird", cardNumber: 3, franco: "3asfoora", pronunciation: "ahs-FOO-rah", arabicScript: "عصفورة", englishName: "Little Bird", rarity: .common, emojiFallback: "🐦", assetName: "Animal-bird", weightInTier: 1, cultureNote: "Egyptians say 'El 3asfoora 2aletli' ('A little birdie told me')."),
        AnimalCard(id: "fish", cardNumber: 4, franco: "Samaka", pronunciation: "SAH-mah-kah", arabicScript: "سمكة", englishName: "Fish", rarity: .common, emojiFallback: "🐟", assetName: "Animal-fish", weightInTier: 1, cultureNote: "Alexandria is famous for fresh grilled 'samak' right by the Mediterranean."),
        AnimalCard(id: "chicken", cardNumber: 5, franco: "Farkha", pronunciation: "FAR-khah", arabicScript: "فرخة", englishName: "Chicken", rarity: .common, emojiFallback: "🐔", assetName: "Animal-chicken", weightInTier: 1, cultureNote: "Plural 'Ferakh' (feh-RAHKH) is what you'll see on every Egyptian restaurant menu."),
        AnimalCard(id: "duck", cardNumber: 6, franco: "Batta", pronunciation: "BAHT-tah", arabicScript: "بطة", englishName: "Duck", rarity: .common, emojiFallback: "🦆", assetName: "Animal-duck", weightInTier: 1, cultureNote: "'Ya batta!' is a playful affectionate nickname in Egyptian Arabic."),
        AnimalCard(id: "rabbit", cardNumber: 7, franco: "Arnab", pronunciation: "AR-nahb", arabicScript: "أرنب", englishName: "Rabbit", rarity: .common, emojiFallback: "🐰", assetName: "Animal-rabbit", weightInTier: 1, cultureNote: "In Cairo slang, 'arnab' is also a funny nickname for 1 million Egyptian pounds!"),
        AnimalCard(id: "mouse", cardNumber: 8, franco: "Far", pronunciation: "fahr", arabicScript: "فار", englishName: "Mouse", rarity: .common, emojiFallback: "🐭", assetName: "Animal-mouse", weightInTier: 1, cultureNote: "Used in classic proverbs about cats and mice ('Zay el 2otta wel far')."),
        AnimalCard(id: "donkey", cardNumber: 9, franco: "7omar", pronunciation: "ho-MAR", arabicScript: "حمار", englishName: "Donkey", rarity: .common, emojiFallback: "🫏", assetName: "Animal-donkey", weightInTier: 1, cultureNote: "Hardworking countryside icon—also playfully used among friends when someone does something silly."),
        AnimalCard(id: "cow", cardNumber: 10, franco: "Ba2ara", pronunciation: "BAH-'ah-rah", arabicScript: "بقرة", englishName: "Cow", rarity: .common, emojiFallback: "🐮", assetName: "Animal-cow", weightInTier: 1, cultureNote: "Crisp glottal stop in the middle: BAH-'ah-rah."),

        // MARK: Rare (9 cards)
        AnimalCard(id: "camel", cardNumber: 11, franco: "Gamal", pronunciation: "GAH-mal", arabicScript: "جمل", englishName: "Camel", rarity: .rare, emojiFallback: "🐪", assetName: "Animal-camel", weightInTier: 1, cultureNote: "Hard Egyptian G! 'Safinet el sa7ara' means 'Ship of the Desert'."),
        AnimalCard(id: "horse", cardNumber: 12, franco: "7osan", pronunciation: "ho-SAHN", arabicScript: "حصان", englishName: "Horse", rarity: .rare, emojiFallback: "🐴", assetName: "Animal-horse", weightInTier: 1, cultureNote: "Egyptian Arabian horses are world-famous for their speed and grace."),
        AnimalCard(id: "monkey", cardNumber: 13, franco: "2ird", pronunciation: "erd", arabicScript: "قرد", englishName: "Monkey", rarity: .rare, emojiFallback: "🐵", assetName: "Animal-monkey", weightInTier: 1, cultureNote: "Calling a hyper kid '2ird' means they're a mischievous little monkey!"),
        AnimalCard(id: "turtle", cardNumber: 14, franco: "Sol7efa", pronunciation: "sol-HEH-fah", arabicScript: "سلحفاة", englishName: "Turtle", rarity: .rare, emojiFallback: "🐢", assetName: "Animal-turtle", weightInTier: 1, cultureNote: "Egyptians joke 'Batee2 zay el sol7efa' ('Slow as a turtle')."),
        AnimalCard(id: "fox", cardNumber: 15, franco: "Ta3lab", pronunciation: "TAH-lahb", arabicScript: "ثعلب", englishName: "Fox", rarity: .rare, emojiFallback: "🦊", assetName: "Animal-fox", weightInTier: 1, cultureNote: "Calling someone 'ta3lab' means they're super clever and street-smart."),
        AnimalCard(id: "gazelle", cardNumber: 16, franco: "Ghazal", pronunciation: "ghah-ZAHL", arabicScript: "غزال", englishName: "Gazelle", rarity: .rare, emojiFallback: "🦌", assetName: "Animal-gazelle", weightInTier: 1, cultureNote: "Poetic Arabic compliment for someone graceful and beautiful ('Zay el ghazal')."),
        AnimalCard(id: "owl", cardNumber: 17, franco: "Boma", pronunciation: "BOO-mah", arabicScript: "بومة", englishName: "Owl", rarity: .rare, emojiFallback: "🦉", assetName: "Animal-owl", weightInTier: 1, cultureNote: "In Egyptian humor, calling someone 'boma' means they're being gloomy or a night owl!"),
        AnimalCard(id: "frog", cardNumber: 18, franco: "Dofda3", pronunciation: "DOF-dah", arabicScript: "ضفدع", englishName: "Frog", rarity: .rare, emojiFallback: "🐸", assetName: "Animal-frog", weightInTier: 1, cultureNote: "Found along the green banks of the Nile River."),
        AnimalCard(id: "wolf", cardNumber: 19, franco: "Deeb", pronunciation: "deeb", arabicScript: "ديب", englishName: "Wolf", rarity: .rare, emojiFallback: "🐺", assetName: "Animal-wolf", weightInTier: 1, cultureNote: "Symbol of sharp instincts in Egyptian folklore."),

        // MARK: Legendary (9 cards)
        AnimalCard(id: "lion", cardNumber: 20, franco: "Asad", pronunciation: "AH-sahd", arabicScript: "أسد", englishName: "Lion", rarity: .legendary, emojiFallback: "🦁", assetName: "Animal-lion", weightInTier: 1, cultureNote: "Huge compliment! Calling someone 'Asad' means they're fearless and awesome."),
        AnimalCard(id: "tiger", cardNumber: 21, franco: "Nimr", pronunciation: "nimr", arabicScript: "نمر", englishName: "Tiger", rarity: .legendary, emojiFallback: "🐯", assetName: "Animal-tiger", weightInTier: 1, cultureNote: "Symbol of fierce strength and agility."),
        AnimalCard(id: "crocodile", cardNumber: 22, franco: "Temsa7", pronunciation: "tem-SAH", arabicScript: "تمساح", englishName: "Nile Crocodile", rarity: .legendary, emojiFallback: "🐊", assetName: "Animal-crocodile", weightInTier: 1, cultureNote: "Iconic guardian of Lake Nasser and ancient Upper Egypt (Sobek)."),
        AnimalCard(id: "falcon", cardNumber: 23, franco: "Sa2r", pronunciation: "sah'r", arabicScript: "صقر", englishName: "Falcon", rarity: .legendary, emojiFallback: "🦅", assetName: "Animal-falcon", weightInTier: 1, cultureNote: "Sacred bird of Horus—symbol of sharp vision and royalty."),
        AnimalCard(id: "eagle", cardNumber: 24, franco: "Nisr", pronunciation: "nisr", arabicScript: "نسر", englishName: "Golden Eagle", rarity: .legendary, emojiFallback: "🦅", assetName: "Animal-eagle", weightInTier: 1, cultureNote: "The Eagle of Saladin stands proudly right in the center of Egypt's flag!"),
        AnimalCard(id: "elephant", cardNumber: 25, franco: "Feel", pronunciation: "feel", arabicScript: "فيل", englishName: "Elephant", rarity: .legendary, emojiFallback: "🐘", assetName: "Animal-elephant", weightInTier: 1, cultureNote: "Rhymes with 'wheel'—unstoppable strength and memory."),
        AnimalCard(id: "giraffe", cardNumber: 26, franco: "Zorafa", pronunciation: "zoh-RAH-fah", arabicScript: "زرافة", englishName: "Giraffe", rarity: .legendary, emojiFallback: "🦒", assetName: "Animal-giraffe", weightInTier: 1, cultureNote: "The English word 'giraffe' actually comes directly from Arabic 'Zorafa'!"),
        AnimalCard(id: "shark", cardNumber: 27, franco: "2ersh", pronunciation: "ersh", arabicScript: "قرش", englishName: "Red Sea Shark", rarity: .legendary, emojiFallback: "🦈", assetName: "Animal-shark", weightInTier: 1, cultureNote: "Fun double meaning: '2ersh' means both Shark and Piaster (Egyptian coin)!"),
        AnimalCard(id: "cobra", cardNumber: 28, franco: "Te3ban", pronunciation: "teh-BAHN", arabicScript: "تعبان", englishName: "Royal Cobra", rarity: .legendary, emojiFallback: "🐍", assetName: "Animal-cobra", weightInTier: 1, cultureNote: "Watch the pronunciation: 'Ta3ban' = tired, 'Te3ban' = snake!"),

        // MARK: Ultra Legendary (5 cards — 1% Drop Rate!)
        AnimalCard(id: "sphinx", cardNumber: 29, franco: "Abu el Houl", pronunciation: "AH-boo el-HOHL", arabicScript: "أبو الهول", englishName: "The Great Sphinx", rarity: .ultraLegendary, emojiFallback: "🦁", assetName: "Animal-sphinx", weightInTier: 1, cultureNote: "Literally 'Father of Awe'—the eternal guardian of the Giza Pyramids."),
        AnimalCard(id: "scarab", cardNumber: 30, franco: "Go3ran Zahabi", pronunciation: "goh-RAHN zah-HAH-bee", arabicScript: "جعران ذهبي", englishName: "Golden Scarab", rarity: .ultraLegendary, emojiFallback: "🪲", assetName: "Animal-scarab", weightInTier: 1, cultureNote: "Ancient Egyptian symbol of rebirth, luck, and the rising sun."),
        AnimalCard(id: "jackal", cardNumber: 31, franco: "Ibn Awa", pronunciation: "ibn AH-wah", arabicScript: "ابن آوى", englishName: "Royal Jackal", rarity: .ultraLegendary, emojiFallback: "🐺", assetName: "Animal-jackal", weightInTier: 1, cultureNote: "The sacred desert jackal of Anubis—guardian of ancient secrets."),
        AnimalCard(id: "phoenix", cardNumber: 32, franco: "3an2a2", pronunciation: "ahn-'AH'", arabicScript: "عنقاء", englishName: "Egyptian Phoenix", rarity: .ultraLegendary, emojiFallback: "🐦‍🔥", assetName: "Animal-phoenix", weightInTier: 1, cultureNote: "Inspired by the ancient Egyptian Bennu bird of Heliopolis that rises anew."),
        AnimalCard(id: "pharaoh_cat", cardNumber: 33, franco: "2otta Far3oneya", pronunciation: "OT-tah far-oh-NEY-yah", arabicScript: "قطة فرعونية", englishName: "Royal Pharaoh Cat", rarity: .ultraLegendary, emojiFallback: "🐈‍⬛", assetName: "Animal-pharaoh_cat", weightInTier: 1, cultureNote: "Sacred cat of Bastet—revered in ancient Egypt as a bringer of joy and protection.")
    ]
}
