import Foundation

enum Language: String, CaseIterable, Identifiable {
    case en, fr, de, it, es, pt, ja, zh

    var id: String { rawValue }

    /// Each language named in itself, for the picker.
    var nativeName: String {
        switch self {
        case .en: "English"
        case .fr: "Français"
        case .de: "Deutsch"
        case .it: "Italiano"
        case .es: "Español"
        case .pt: "Português"
        case .ja: "日本語"
        case .zh: "中文"
        }
    }

    var locale: Locale { Locale(identifier: self == .zh ? "zh-Hans" : rawValue) }
}

/// Every piece of interface text, in all supported languages.
enum L10n {
    nonisolated(unsafe) static var current: Language = .en

    enum Key {
        case tracker, tags, today, newNote, note, statistics, language
        case format, bold, italic, underline, strikethrough
        case dayMenu, previousDay, nextDay
        case character, characters, word, words
        case dayWritten, daysWritten, charAverage, charsAverage, dayInARow, daysInARow
        case noteCount, notesCount
        case exportPDF
        case appearance, appearanceSystem, appearanceLight, appearanceDark
        case notesFolder, chooseFolder, change, showInFinder, welcomeTitle, welcomeBody, saveFailed
    }

    static func t(_ key: Key) -> String { table[key]?[current] ?? table[key]?[.en] ?? "" }

    /// `count` followed by the singular or plural label.
    static func plural(_ count: Int, _ one: Key, _ many: Key) -> String { t(count > 1 ? many : one) }

    private static let table: [Key: [Language: String]] = [
        .tracker: [.en: "Tracker", .fr: "Tracker", .de: "Tracker", .it: "Tracker", .es: "Tracker", .pt: "Tracker", .ja: "トラッカー", .zh: "追踪"],
        .tags: [.en: "Tags", .fr: "Tags", .de: "Tags", .it: "Tag", .es: "Etiquetas", .pt: "Etiquetas", .ja: "タグ", .zh: "标签"],
        .today: [.en: "Today", .fr: "Aujourd’hui", .de: "Heute", .it: "Oggi", .es: "Hoy", .pt: "Hoje", .ja: "今日", .zh: "今天"],
        .newNote: [.en: "New note", .fr: "Nouvelle note", .de: "Neue Notiz", .it: "Nuova nota", .es: "Nueva nota", .pt: "Nova nota", .ja: "新規ノート", .zh: "新建笔记"],
        .note: [.en: "Note", .fr: "Note", .de: "Notiz", .it: "Nota", .es: "Nota", .pt: "Nota", .ja: "ノート", .zh: "笔记"],
        .statistics: [.en: "Statistics", .fr: "Statistiques", .de: "Statistik", .it: "Statistiche", .es: "Estadísticas", .pt: "Estatísticas", .ja: "統計", .zh: "统计"],
        .language: [.en: "Language", .fr: "Langue", .de: "Sprache", .it: "Lingua", .es: "Idioma", .pt: "Idioma", .ja: "言語", .zh: "语言"],

        .format: [.en: "Format", .fr: "Format", .de: "Format", .it: "Formato", .es: "Formato", .pt: "Formatar", .ja: "書式", .zh: "格式"],
        .bold: [.en: "Bold", .fr: "Gras", .de: "Fett", .it: "Grassetto", .es: "Negrita", .pt: "Negrito", .ja: "太字", .zh: "粗体"],
        .italic: [.en: "Italic", .fr: "Italique", .de: "Kursiv", .it: "Corsivo", .es: "Cursiva", .pt: "Itálico", .ja: "斜体", .zh: "斜体"],
        .underline: [.en: "Underline", .fr: "Souligné", .de: "Unterstrichen", .it: "Sottolineato", .es: "Subrayado", .pt: "Sublinhado", .ja: "下線", .zh: "下划线"],
        .strikethrough: [.en: "Strikethrough", .fr: "Rayé", .de: "Durchgestrichen", .it: "Barrato", .es: "Tachado", .pt: "Riscado", .ja: "取り消し線", .zh: "删除线"],

        .dayMenu: [.en: "Day", .fr: "Jour", .de: "Tag", .it: "Giorno", .es: "Día", .pt: "Dia", .ja: "日付", .zh: "日期"],
        .previousDay: [.en: "Previous day", .fr: "Jour précédent", .de: "Vorheriger Tag", .it: "Giorno precedente", .es: "Día anterior", .pt: "Dia anterior", .ja: "前の日", .zh: "前一天"],
        .nextDay: [.en: "Next day", .fr: "Jour suivant", .de: "Nächster Tag", .it: "Giorno successivo", .es: "Día siguiente", .pt: "Próximo dia", .ja: "次の日", .zh: "后一天"],

        .character: [.en: "character", .fr: "caractère", .de: "Zeichen", .it: "carattere", .es: "carácter", .pt: "caractere", .ja: "文字", .zh: "个字符"],
        .characters: [.en: "characters", .fr: "caractères", .de: "Zeichen", .it: "caratteri", .es: "caracteres", .pt: "caracteres", .ja: "文字", .zh: "个字符"],
        .word: [.en: "word", .fr: "mot", .de: "Wort", .it: "parola", .es: "palabra", .pt: "palavra", .ja: "語", .zh: "个词"],
        .words: [.en: "words", .fr: "mots", .de: "Wörter", .it: "parole", .es: "palabras", .pt: "palavras", .ja: "語", .zh: "个词"],

        .dayWritten: [.en: "day written", .fr: "jour écrit", .de: "Tag geschrieben", .it: "giorno scritto", .es: "día escrito", .pt: "dia escrito", .ja: "日 記録", .zh: "天已写"],
        .daysWritten: [.en: "days written", .fr: "jours écrits", .de: "Tage geschrieben", .it: "giorni scritti", .es: "días escritos", .pt: "dias escritos", .ja: "日 記録", .zh: "天已写"],
        .charAverage: [.en: "character on average", .fr: "caractère en moyenne", .de: "Zeichen im Schnitt", .it: "carattere in media", .es: "carácter de media", .pt: "caractere em média", .ja: "文字（平均）", .zh: "个字符（平均）"],
        .charsAverage: [.en: "characters on average", .fr: "caractères en moyenne", .de: "Zeichen im Schnitt", .it: "caratteri in media", .es: "caracteres de media", .pt: "caracteres em média", .ja: "文字（平均）", .zh: "个字符（平均）"],
        .dayInARow: [.en: "day in a row", .fr: "jour de suite", .de: "Tag in Folge", .it: "giorno di fila", .es: "día seguido", .pt: "dia seguido", .ja: "日連続", .zh: "天连续"],
        .daysInARow: [.en: "days in a row", .fr: "jours de suite", .de: "Tage in Folge", .it: "giorni di fila", .es: "días seguidos", .pt: "dias seguidos", .ja: "日連続", .zh: "天连续"],

        .noteCount: [.en: "note", .fr: "note", .de: "Notiz", .it: "nota", .es: "nota", .pt: "nota", .ja: "件のノート", .zh: "条笔记"],
        .notesCount: [.en: "notes", .fr: "notes", .de: "Notizen", .it: "note", .es: "notas", .pt: "notas", .ja: "件のノート", .zh: "条笔记"],

        .exportPDF: [.en: "Export as PDF…", .fr: "Exporter en PDF…", .de: "Als PDF exportieren…", .it: "Esporta come PDF…", .es: "Exportar como PDF…", .pt: "Exportar como PDF…", .ja: "PDFとして書き出す…", .zh: "导出为 PDF…"],
        .appearance: [.en: "Appearance", .fr: "Apparence", .de: "Erscheinungsbild", .it: "Aspetto", .es: "Apariencia", .pt: "Aparência", .ja: "外観", .zh: "外观"],
        .appearanceSystem: [.en: "System", .fr: "Système", .de: "System", .it: "Sistema", .es: "Sistema", .pt: "Sistema", .ja: "システム", .zh: "跟随系统"],
        .appearanceLight: [.en: "Day", .fr: "Jour", .de: "Tag", .it: "Giorno", .es: "Día", .pt: "Dia", .ja: "ライト", .zh: "浅色"],
        .appearanceDark: [.en: "Night", .fr: "Nuit", .de: "Nacht", .it: "Notte", .es: "Noche", .pt: "Noite", .ja: "ダーク", .zh: "深色"],
        .notesFolder: [.en: "Notes folder", .fr: "Dossier des notes", .de: "Notizordner", .it: "Cartella delle note", .es: "Carpeta de notas", .pt: "Pasta das notas", .ja: "ノートのフォルダ", .zh: "笔记文件夹"],
        .chooseFolder: [.en: "Choose folder…", .fr: "Choisir un dossier…", .de: "Ordner wählen…", .it: "Scegli cartella…", .es: "Elegir carpeta…", .pt: "Escolher pasta…", .ja: "フォルダを選択…", .zh: "选择文件夹…"],
        .change: [.en: "Change…", .fr: "Modifier…", .de: "Ändern…", .it: "Cambia…", .es: "Cambiar…", .pt: "Alterar…", .ja: "変更…", .zh: "更改…"],
        .showInFinder: [.en: "Show in Finder", .fr: "Afficher dans le Finder", .de: "Im Finder zeigen", .it: "Mostra nel Finder", .es: "Mostrar en el Finder", .pt: "Mostrar no Finder", .ja: "Finderで表示", .zh: "在访达中显示"],
        .welcomeTitle: [.en: "Where should your notes live?", .fr: "Où ranger vos notes ?", .de: "Wo sollen deine Notizen liegen?", .it: "Dove salvare le tue note?", .es: "¿Dónde guardar tus notas?", .pt: "Onde guardar as tuas notas?", .ja: "ノートの保存先", .zh: "笔记保存在哪里？"],
        .welcomeBody: [.en: "Pick a folder for your journal. Each note is saved there as a plain Markdown file.", .fr: "Choisissez un dossier pour votre journal. Chaque note y est enregistrée en simple fichier Markdown.", .de: "Wähle einen Ordner für dein Journal. Jede Notiz wird dort als einfache Markdown-Datei gespeichert.", .it: "Scegli una cartella per il tuo diario. Ogni nota viene salvata lì come semplice file Markdown.", .es: "Elige una carpeta para tu diario. Cada nota se guarda allí como un archivo Markdown.", .pt: "Escolhe uma pasta para o teu diário. Cada nota é guardada lá como um ficheiro Markdown.", .ja: "日記用のフォルダを選んでください。各ノートはMarkdownファイルとして保存されます。", .zh: "为你的日记选择一个文件夹。每条笔记都会以 Markdown 文件保存在那里。"],
        .saveFailed: [.en: "Can’t save to the notes folder. Choose it again to keep writing.", .fr: "Impossible d’enregistrer dans le dossier des notes. Choisissez-le à nouveau pour continuer.", .de: "Speichern im Notizordner nicht möglich. Wähle ihn erneut aus.", .it: "Impossibile salvare nella cartella delle note. Selezionala di nuovo.", .es: "No se puede guardar en la carpeta de notas. Vuelve a elegirla.", .pt: "Não é possível guardar na pasta das notas. Escolhe-a de novo.", .ja: "ノートのフォルダに保存できません。もう一度選択してください。", .zh: "无法保存到笔记文件夹。请重新选择。"],
    ]
}
