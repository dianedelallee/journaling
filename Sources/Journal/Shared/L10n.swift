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
        case writing, font, fontModern, fontHandwriting, fontTypewriter, fontSample, textSize, sizeSmall, sizeMedium, sizeLarge
        case plusTitle, plusSubtitle, remindersTitle, remindersInfo, reminderTime, reminderTitle, notificationsOff
        case lockTitle, lockInfo, lockReason, unlockReason, lockedTitle, unlock, restorePurchases, purchased, general
        case settings, done, notesOnDevice
        case syncTitle, syncInfo, syncNoAccount, syncNeedsFolder, syncFolder, syncWorking, syncTryAgain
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
        .writing: [.en: "Writing", .fr: "Écriture", .de: "Schreiben", .it: "Scrittura", .es: "Escritura", .pt: "Escrita", .ja: "書く", .zh: "书写"],
        .font: [.en: "Font", .fr: "Police", .de: "Schrift", .it: "Carattere", .es: "Tipografía", .pt: "Tipo de letra", .ja: "フォント", .zh: "字体"],
        .fontModern: [.en: "Modern", .fr: "Moderne", .de: "Modern", .it: "Moderno", .es: "Moderna", .pt: "Moderna", .ja: "モダン", .zh: "现代"],
        .fontHandwriting: [.en: "Handwriting", .fr: "Manuscrite", .de: "Handschrift", .it: "A mano", .es: "Manuscrita", .pt: "Manuscrita", .ja: "手書き", .zh: "手写"],
        .fontTypewriter: [.en: "Typewriter", .fr: "Machine à écrire", .de: "Schreibmaschine", .it: "Macchina da scrivere", .es: "Máquina de escribir", .pt: "Máquina de escrever", .ja: "タイプライター", .zh: "打字机"],
        .textSize: [.en: "Text size", .fr: "Taille du texte", .de: "Textgröße", .it: "Dimensione del testo", .es: "Tamaño del texto", .pt: "Tamanho do texto", .ja: "文字の大きさ", .zh: "文字大小"],
        .sizeSmall: [.en: "Small", .fr: "Petite", .de: "Klein", .it: "Piccola", .es: "Pequeño", .pt: "Pequeno", .ja: "小", .zh: "小"],
        .sizeMedium: [.en: "Medium", .fr: "Moyenne", .de: "Mittel", .it: "Media", .es: "Mediano", .pt: "Médio", .ja: "中", .zh: "中"],
        .sizeLarge: [.en: "Large", .fr: "Grande", .de: "Groß", .it: "Grande", .es: "Grande", .pt: "Grande", .ja: "大", .zh: "大"],
        .fontSample: [.en: "A quiet page for every day.", .fr: "Une page sereine chaque jour.", .de: "Eine ruhige Seite für jeden Tag.", .it: "Una pagina tranquilla per ogni giorno.", .es: "Una página tranquila para cada día.", .pt: "Uma página tranquila para cada dia.", .ja: "毎日のための静かなページ。", .zh: "每一天的一页宁静。"],
        .plusTitle: [.en: "Journaling Plus", .fr: "Journaling Plus", .de: "Journaling Plus", .it: "Journaling Plus", .es: "Journaling Plus", .pt: "Journaling Plus", .ja: "Journaling Plus", .zh: "Journaling Plus"],
        .plusSubtitle: [.en: "One-time purchases, no subscription. Writing stays free.", .fr: "Achats uniques, sans abonnement. Écrire reste gratuit.", .de: "Einmalkäufe, kein Abo. Schreiben bleibt kostenlos.", .it: "Acquisti singoli, nessun abbonamento. Scrivere resta gratis.", .es: "Compras únicas, sin suscripción. Escribir sigue siendo gratis.", .pt: "Compras únicas, sem assinatura. Escrever continua gratuito.", .ja: "買い切り、サブスクなし。書くことは無料のまま。", .zh: "一次性购买，无需订阅。书写始终免费。"],
        .remindersTitle: [.en: "Reminders & daily questions", .fr: "Rappels et questions du jour", .de: "Erinnerungen & Tagesfragen", .it: "Promemoria e domande del giorno", .es: "Recordatorios y preguntas del día", .pt: "Lembretes e perguntas do dia", .ja: "リマインダーと今日の問い", .zh: "提醒与每日一问"],
        .remindersInfo: [.en: "A gentle reminder at the time you choose, and a question on today's empty page to get you started.", .fr: "Un rappel à l’heure de votre choix, et une question sur la page du jour pour vous lancer.", .de: "Eine sanfte Erinnerung zur gewählten Zeit und eine Frage auf der leeren Seite von heute.", .it: "Un promemoria all’ora che scegli e una domanda sulla pagina vuota di oggi per iniziare.", .es: "Un recordatorio a la hora que elijas y una pregunta en la página vacía de hoy para empezar.", .pt: "Um lembrete à hora que escolheres e uma pergunta na página vazia de hoje para começar.", .ja: "好きな時間にそっとお知らせし、今日の白いページに問いを表示します。", .zh: "在你选择的时间轻声提醒，并在今天的空白页上给出一个问题。"],
        .reminderTime: [.en: "Remind me at", .fr: "Me le rappeler à", .de: "Erinnern um", .it: "Ricordamelo alle", .es: "Recordármelo a las", .pt: "Lembrar-me às", .ja: "通知時刻", .zh: "提醒时间"],
        .reminderTitle: [.en: "A moment to write", .fr: "Un moment pour écrire", .de: "Zeit zum Schreiben", .it: "Un momento per scrivere", .es: "Un momento para escribir", .pt: "Um momento para escrever", .ja: "書く時間です", .zh: "写一写的时间"],
        .notificationsOff: [.en: "Notifications are off for Journal in System Settings.", .fr: "Les notifications de Journal sont désactivées dans les Réglages Système.", .de: "Mitteilungen für Journal sind in den Systemeinstellungen aus.", .it: "Le notifiche di Journal sono disattivate nelle Impostazioni di Sistema.", .es: "Las notificaciones de Journal están desactivadas en Ajustes del Sistema.", .pt: "As notificações do Journal estão desativadas nas Definições do Sistema.", .ja: "システム設定でJournalの通知がオフになっています。", .zh: "Journal 的通知已在系统设置中关闭。"],
        .lockTitle: [.en: "App lock", .fr: "Verrouillage de l’app", .de: "App-Sperre", .it: "Blocco dell’app", .es: "Bloqueo de la app", .pt: "Bloqueio da app", .ja: "アプリのロック", .zh: "应用锁"],
        .lockInfo: [.en: "Unlock with Face ID, Touch ID or your password. Your notes stay plain files.", .fr: "Déverrouillez avec Face ID, Touch ID ou votre code. Vos notes restent de simples fichiers.", .de: "Entsperre mit Face ID, Touch ID oder deinem Code. Deine Notizen bleiben einfache Dateien.", .it: "Sblocca con Face ID, Touch ID o il codice. Le tue note restano semplici file.", .es: "Desbloquea con Face ID, Touch ID o tu código. Tus notas siguen siendo archivos.", .pt: "Desbloqueia com Face ID, Touch ID ou o teu código. As tuas notas continuam a ser ficheiros.", .ja: "Face ID、Touch ID、またはパスコードで解除します。ノートはただのファイルのままです。", .zh: "使用面容 ID、触控 ID 或密码解锁。笔记仍是普通文件。"],
        .lockReason: [.en: "turn on the lock", .fr: "activer le verrouillage", .de: "die Sperre einzuschalten", .it: "attivare il blocco", .es: "activar el bloqueo", .pt: "ativar o bloqueio", .ja: "ロックをオンにする", .zh: "开启锁定"],
        .unlockReason: [.en: "unlock your journal", .fr: "déverrouiller votre journal", .de: "dein Journal zu entsperren", .it: "sbloccare il tuo diario", .es: "desbloquear tu diario", .pt: "desbloquear o teu diário", .ja: "日記のロックを解除する", .zh: "解锁你的日记"],
        .lockedTitle: [.en: "Your journal is locked", .fr: "Votre journal est verrouillé", .de: "Dein Journal ist gesperrt", .it: "Il tuo diario è bloccato", .es: "Tu diario está bloqueado", .pt: "O teu diário está bloqueado", .ja: "日記はロックされています", .zh: "你的日记已锁定"],
        .unlock: [.en: "Unlock", .fr: "Déverrouiller", .de: "Entsperren", .it: "Sblocca", .es: "Desbloquear", .pt: "Desbloquear", .ja: "ロックを解除", .zh: "解锁"],
        .restorePurchases: [.en: "Restore purchases", .fr: "Restaurer les achats", .de: "Käufe wiederherstellen", .it: "Ripristina acquisti", .es: "Restaurar compras", .pt: "Restaurar compras", .ja: "購入を復元", .zh: "恢复购买"],
        .purchased: [.en: "Purchased", .fr: "Acheté", .de: "Gekauft", .it: "Acquistato", .es: "Comprado", .pt: "Comprado", .ja: "購入済み", .zh: "已购买"],
        .general: [.en: "General", .fr: "Général", .de: "Allgemein", .it: "Generale", .es: "General", .pt: "Geral", .ja: "一般", .zh: "通用"],
        .settings: [.en: "Settings", .fr: "Réglages", .de: "Einstellungen", .it: "Impostazioni", .es: "Ajustes", .pt: "Definições", .ja: "設定", .zh: "设置"],
        .done: [.en: "Done", .fr: "OK", .de: "Fertig", .it: "Fine", .es: "OK", .pt: "OK", .ja: "完了", .zh: "完成"],
        .notesOnDevice: [.en: "Your notes are saved on this device as Markdown files, in the Files app under Journaling.", .fr: "Vos notes sont enregistrées sur cet appareil en fichiers Markdown, dans l’app Fichiers, dossier Journaling.", .de: "Deine Notizen liegen als Markdown-Dateien auf diesem Gerät, in der Dateien-App unter Journaling.", .it: "Le tue note sono salvate su questo dispositivo come file Markdown, nell’app File, cartella Journaling.", .es: "Tus notas se guardan en este dispositivo como archivos Markdown, en la app Archivos, carpeta Journaling.", .pt: "As tuas notas são guardadas neste dispositivo como ficheiros Markdown, na app Ficheiros, pasta Journaling.", .ja: "ノートはこのデバイスにMarkdownファイルとして保存され、「ファイル」アプリのJournalingフォルダにあります。", .zh: "笔记以 Markdown 文件保存在本设备上，位于“文件”应用的 Journaling 文件夹中。"],
        .syncTitle: [.en: "Sync with iCloud", .fr: "Synchronisation iCloud", .de: "Mit iCloud synchronisieren", .it: "Sincronizza con iCloud", .es: "Sincronizar con iCloud", .pt: "Sincronizar com o iCloud", .ja: "iCloudで同期", .zh: "通过 iCloud 同步"],
        .syncInfo: [.en: "Your notes on your Mac, iPhone and iPad, kept in iCloud Drive › Journaling as plain files. Turning it on copies your notes there.", .fr: "Vos notes sur votre Mac, iPhone et iPad, dans iCloud Drive › Journaling, en fichiers simples. L’activer y copie vos notes.", .de: "Deine Notizen auf Mac, iPhone und iPad, als einfache Dateien in iCloud Drive › Journaling. Beim Einschalten werden sie dorthin kopiert.", .it: "Le tue note su Mac, iPhone e iPad, in iCloud Drive › Journaling come semplici file. Attivandola, le note vengono copiate lì.", .es: "Tus notas en tu Mac, iPhone y iPad, en iCloud Drive › Journaling como archivos simples. Al activarla, se copian allí.", .pt: "As tuas notas no Mac, iPhone e iPad, no iCloud Drive › Journaling como ficheiros simples. Ao ativar, são copiadas para lá.", .ja: "Mac、iPhone、iPadのノートを、iCloud Drive › Journalingにそのままのファイルで保存します。オンにするとノートがコピーされます。", .zh: "在 Mac、iPhone 和 iPad 上使用同一份笔记，以普通文件保存在 iCloud 云盘 › Journaling。开启时会把笔记复制过去。"],
        .syncNoAccount: [.en: "iCloud isn’t available. Sign in to iCloud with iCloud Drive turned on, or turn sync off in Settings.", .fr: "iCloud n’est pas disponible. Connectez-vous à iCloud avec iCloud Drive activé, ou désactivez la synchronisation dans les réglages.", .de: "iCloud ist nicht verfügbar. Melde dich mit aktiviertem iCloud Drive bei iCloud an oder schalte die Synchronisierung in den Einstellungen aus.", .it: "iCloud non è disponibile. Accedi a iCloud con iCloud Drive attivo, oppure disattiva la sincronizzazione nelle impostazioni.", .es: "iCloud no está disponible. Inicia sesión en iCloud con iCloud Drive activado, o desactiva la sincronización en Ajustes.", .pt: "O iCloud não está disponível. Inicia sessão no iCloud com o iCloud Drive ativo, ou desativa a sincronização nas definições.", .ja: "iCloudを利用できません。iCloud Driveをオンにしてサインインするか、設定で同期をオフにしてください。", .zh: "iCloud 不可用。请登录 iCloud 并开启 iCloud 云盘，或在设置中关闭同步。"],
        .syncNeedsFolder: [.en: "Choose a notes folder on this Mac first, so your notes can be copied back.", .fr: "Choisissez d’abord un dossier de notes sur ce Mac, pour que vos notes puissent y être recopiées.", .de: "Wähle zuerst einen Notizordner auf diesem Mac, damit deine Notizen zurückkopiert werden können.", .it: "Scegli prima una cartella delle note su questo Mac, così le note possono essere ricopiate.", .es: "Elige primero una carpeta de notas en este Mac para poder copiar tus notas de vuelta.", .pt: "Escolhe primeiro uma pasta de notas neste Mac, para as notas poderem ser copiadas de volta.", .ja: "ノートを戻せるように、先にこのMacでノートのフォルダを選んでください。", .zh: "请先在这台 Mac 上选择笔记文件夹，以便把笔记复制回来。"],
        .syncFolder: [.en: "iCloud Drive › Journaling", .fr: "iCloud Drive › Journaling", .de: "iCloud Drive › Journaling", .it: "iCloud Drive › Journaling", .es: "iCloud Drive › Journaling", .pt: "iCloud Drive › Journaling", .ja: "iCloud Drive › Journaling", .zh: "iCloud 云盘 › Journaling"],
        .syncWorking: [.en: "Copying your notes…", .fr: "Copie de vos notes…", .de: "Notizen werden kopiert …", .it: "Copia delle note…", .es: "Copiando tus notas…", .pt: "A copiar as notas…", .ja: "ノートをコピーしています…", .zh: "正在复制笔记…"],
        .syncTryAgain: [.en: "iCloud hasn’t finished listing or downloading your notes. Nothing was changed: try again in a minute.", .fr: "iCloud n’a pas fini de lister ou de télécharger vos notes. Rien n’a été modifié : réessayez dans une minute.", .de: "iCloud hat deine Notizen noch nicht vollständig aufgelistet oder geladen. Nichts wurde geändert: versuche es in einer Minute erneut.", .it: "iCloud non ha ancora finito di elencare o scaricare le note. Non è cambiato nulla: riprova tra un minuto.", .es: "iCloud aún no ha terminado de listar o descargar tus notas. No se ha cambiado nada: inténtalo de nuevo en un minuto.", .pt: "O iCloud ainda não acabou de listar ou descarregar as notas. Nada foi alterado: tenta de novo daqui a um minuto.", .ja: "iCloudがまだノートの一覧や読み込みを終えていません。何も変更していません。1分後にもう一度お試しください。", .zh: "iCloud 尚未完成笔记的列出或下载。未做任何更改，请一分钟后再试。"],
        .notesFolder: [.en: "Notes folder", .fr: "Dossier des notes", .de: "Notizordner", .it: "Cartella delle note", .es: "Carpeta de notas", .pt: "Pasta das notas", .ja: "ノートのフォルダ", .zh: "笔记文件夹"],
        .chooseFolder: [.en: "Choose folder…", .fr: "Choisir un dossier…", .de: "Ordner wählen…", .it: "Scegli cartella…", .es: "Elegir carpeta…", .pt: "Escolher pasta…", .ja: "フォルダを選択…", .zh: "选择文件夹…"],
        .change: [.en: "Change…", .fr: "Modifier…", .de: "Ändern…", .it: "Cambia…", .es: "Cambiar…", .pt: "Alterar…", .ja: "変更…", .zh: "更改…"],
        .showInFinder: [.en: "Show in Finder", .fr: "Afficher dans le Finder", .de: "Im Finder zeigen", .it: "Mostra nel Finder", .es: "Mostrar en el Finder", .pt: "Mostrar no Finder", .ja: "Finderで表示", .zh: "在访达中显示"],
        .welcomeTitle: [.en: "Where should your notes live?", .fr: "Où ranger vos notes ?", .de: "Wo sollen deine Notizen liegen?", .it: "Dove salvare le tue note?", .es: "¿Dónde guardar tus notas?", .pt: "Onde guardar as tuas notas?", .ja: "ノートの保存先", .zh: "笔记保存在哪里？"],
        .welcomeBody: [.en: "Pick a folder for your journal. Each note is saved there as a plain Markdown file.", .fr: "Choisissez un dossier pour votre journal. Chaque note y est enregistrée en simple fichier Markdown.", .de: "Wähle einen Ordner für dein Journal. Jede Notiz wird dort als einfache Markdown-Datei gespeichert.", .it: "Scegli una cartella per il tuo diario. Ogni nota viene salvata lì come semplice file Markdown.", .es: "Elige una carpeta para tu diario. Cada nota se guarda allí como un archivo Markdown.", .pt: "Escolhe uma pasta para o teu diário. Cada nota é guardada lá como um ficheiro Markdown.", .ja: "日記用のフォルダを選んでください。各ノートはMarkdownファイルとして保存されます。", .zh: "为你的日记选择一个文件夹。每条笔记都会以 Markdown 文件保存在那里。"],
        .saveFailed: [.en: "Can’t save to the notes folder. Choose it again to keep writing.", .fr: "Impossible d’enregistrer dans le dossier des notes. Choisissez-le à nouveau pour continuer.", .de: "Speichern im Notizordner nicht möglich. Wähle ihn erneut aus.", .it: "Impossibile salvare nella cartella delle note. Selezionala di nuovo.", .es: "No se puede guardar en la carpeta de notas. Vuelve a elegirla.", .pt: "Não é possível guardar na pasta das notas. Escolhe-a de novo.", .ja: "ノートのフォルダに保存できません。もう一度選択してください。", .zh: "无法保存到笔记文件夹。请重新选择。"],
    ]
}
