import Foundation

/// The name sets of the Yaniv table (board N1, decisions 100 and 104). The default is the set of the app's language, so
/// nobody has to open the picker. Names are fictional or common; **none is a name of the group or a friend (decision 55)**, no
/// real product or company, and the Chinese-style set is bots of the game, not a claim about artificial intelligence. Typed
/// names stay on the phone and are never sent or measured. The Russian and Georgian sets are drafts nobody has read yet.
public enum YanivNames {
    public enum SetId: String, CaseIterable, Codable, Sendable { case language, georgian, lifts, ski, biblical, chinese }

    public static let maxLength = 14

    /// Five names per set and language (the bots; the table has at most five bots).
    public static func names(_ set: SetId, _ lang: Lang) -> [String] {
        switch set {
        case .language:
            switch lang {
            case .he: return ["נועה", "גיל", "דור", "מאיה", "עומר"]
            case .en: return ["Alex", "Sam", "Maya", "Leo", "Nina"]
            case .ru: return ["Аня", "Миша", "Катя", "Дима", "Оля"]
            case .ka: return ["ნინო", "გიორგი", "თამარი", "ლევანი", "მარიამი"]
            }
        case .georgian:
            switch lang {
            case .ru: return ["Нино", "Гиорги", "Тамар", "Леван", "Мариам"]
            case .ka: return ["ნინო", "გიორგი", "თამარი", "ლევანი", "მარიამი"]
            default: return ["Nino", "Giorgi", "Tamar", "Levan", "Mariam"]
            }
        case .lifts: return ["Kudebi", "Soliko", "Sadzele", "Pirveli", "Shino"]
        case .ski:
            switch lang {
            case .he: return ["אבקה", "קרחון", "פיסטה", "שלגון", "סלאלום"]
            case .en: return ["Powder", "Glacier", "Piste", "Slush", "Slalom"]
            case .ru: return ["Пудра", "Лёд", "Трасса", "Снежок", "Слалом"]
            case .ka: return ["ფხვნილი", "ყინული", "ტრასა", "თოვლი", "სლალომი"]
            }
        case .biblical:
            switch lang {
            case .he: return ["אסתר", "רות", "יוסף", "דבורה", "שמעון"]
            case .en: return ["Esther", "Ruth", "Joseph", "Deborah", "Simeon"]
            case .ru: return ["Эсфирь", "Руфь", "Иосиф", "Дебора", "Симеон"]
            case .ka: return ["ესთერი", "რუთი", "იოსები", "დებორა", "სიმონი"]
            }
        case .chinese:
            return lang == .ru ? ["Лин Мэй", "Чэнь Вэй", "Хао Цзюнь", "Лань Сю", "Юй Бао"] : ["Lin Mei", "Chen Wei", "Hao Jun", "Lan Xiu", "Yu Bao"]
        }
    }

    /// The sets of the picker: in Georgian the language set is the Georgian one, so five are distinct there.
    public static func picker(_ lang: Lang) -> [SetId] { lang == .ka ? [.language, .lifts, .ski, .biblical, .chinese] : SetId.allCases }

    /// One line, at most 14 characters, no line breaks; empty after trimming means "use the set's name".
    public static func clean(_ raw: String) -> String {
        let one = raw.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
        return String(one.prefix(maxLength))
    }

    /// The name shown for a seat: the typed name, or the set's name for the bot seat (`bot` = 0 for the first bot), or the
    /// fallback `Player N` (the app's string) when there is neither.
    public static func shown(typed: String?, set: SetId, lang: Lang, bot: Int?, fallback: String) -> String {
        let t = clean(typed ?? "")
        if !t.isEmpty { return t }
        if let bot, bot >= 0 { let ns = names(set, lang); if bot < ns.count { return ns[bot] } }
        return fallback
    }

    /// The set a new table starts with: the language set (the first of the picker).
    public static func defaultSet(_ lang: Lang) -> SetId { .language }
}
