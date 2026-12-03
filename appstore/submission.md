# App Store submission

Everything to paste into App Store Connect, field by field. English is the primary language; add French as a second localization (App Information → Localizable information → + French).

## 1. Create the app (Apps → +)

| Field | Value |
|---|---|
| Platform | macOS |
| Name | see below |
| Primary language | English (U.S.) |
| Bundle ID | `com.dianedelallee.journaling` (register it first in Certificates, Identifiers & Profiles) |
| SKU | `journaling-mac-1` |
| User access | Full access |

## 2. App Information

| Field | EN | FR |
|---|---|---|
| Name (30) | Journaling: Dot Grid Diary | Journaling : carnet à points |
| Subtitle (30) | A quiet page for every day | Une page sereine chaque jour |

Names must be unique on the store. If taken, fallbacks: `Journaling — Daily Notes`, `Midday Journal`.

- **Category:** Lifestyle; secondary: Productivity
- **Content rights:** No third-party content
- **Age rating:** answer "None" to every question → 4+
- **Privacy policy URL:** https://www.fatalement.com/journaling/privacy.html

## 3. App Privacy

Get started → "No, we do not collect data from this app" → publish. The label reads **Data Not Collected**.

## 4. Pricing and Availability

Price: Free (or your choice), all countries.

## 5. Version page (macOS App 1.0)

### Promotional text (170, can be changed without review)

EN: Open the app, today's page is waiting. A calm dot-grid notebook for your Mac, with a year tracker to keep the habit going and PDF export to print your pages.

FR : Ouvrez l'app, la page du jour vous attend. Un carnet à points tout en douceur pour votre Mac, avec un tracker annuel pour garder l'habitude et l'export PDF.

### Description

**EN**

```
Journaling is a quiet place to write every day.

Open the app and today's page is already there, on cream dot-grid paper inspired by Japanese notebooks. Two small tag boxes and the date sit at the top of the page, like in a paper journal. Nothing else gets in the way.

• Today's page, ready the moment you open the app
• Several notes per day, each with two tags
• Just enough formatting: bold, italic, underline, strikethrough
• A year tracker that fills in as you write your daily notes, with your streak and average length
• Find any note by tag
• Export a note or your tracker as an A5 PDF, ready to print
• Live character and word count
• Day or night: cream paper or black paper, your choice in Settings
• Available in English, French, German, Italian, Spanish, Portuguese, Japanese and Chinese

Your notes are yours. They are saved as plain Markdown files in a folder you choose, so you can read them with any app, back them up or sync them with iCloud Drive. No account, no tracking, no network.
```

**FR**

```
Journaling est un endroit calme pour écrire chaque jour.

Ouvrez l'app : la page du jour est déjà là, sur un papier crème à points inspiré des carnets japonais. Deux petites cases pour vos tags et la date en haut de la page, comme dans un vrai carnet. Rien d'autre ne vient vous distraire.

• La page du jour, prête dès l'ouverture
• Plusieurs notes par jour, chacune avec deux tags
• Juste ce qu'il faut de mise en forme : gras, italique, souligné, barré
• Un tracker annuel qui se remplit au fil de vos notes du quotidien, avec votre série et la longueur moyenne
• Retrouvez chaque note par tag
• Exportez une note ou votre tracker en PDF A5, prêt à imprimer
• Nombre de caractères et de mots en direct
• Jour ou nuit : papier crème ou papier noir, au choix dans les réglages
• Disponible en français, anglais, allemand, italien, espagnol, portugais, japonais et chinois

Vos notes vous appartiennent. Elles sont enregistrées en fichiers Markdown dans le dossier de votre choix : lisibles avec n'importe quelle app, faciles à sauvegarder ou à synchroniser avec iCloud Drive. Pas de compte, pas de suivi, pas de réseau.
```

### Keywords (100, comma-separated, no spaces needed)

EN: `diary,daily,notes,writing,dot grid,notebook,tracker,habit,markdown,minimal,gratitude,pdf,midori`

FR : `journal intime,carnet,quotidien,notes,écriture,points,tracker,habitude,markdown,minimaliste,pdf`

(Words already in the name or subtitle are indexed anyway, so they are left out.)

### URLs

| Field | Value |
|---|---|
| Support URL | https://www.fatalement.com/journaling/ |
| Marketing URL | https://www.fatalement.com/journaling/ |
| Copyright | © 2026 Diane Delallée |

### Screenshots (2880 × 1800, up to 10)

Upload in order 1 → 5 (5 is the day / night split):
- EN: `appstore/screenshots/en/`
- FR: `appstore/screenshots/fr/`

### App preview (optional, up to 3)

`appstore/preview/preview-en.mp4`: 1920 × 1080, H.264, 25.8 s, silent stereo track. It can be uploaded to both localizations. Choose the poster frame around 0:19 (the formatted note).

### App Review Information

- Sign-in required: **No**
- Contact: your name, phone, email
- Notes:

```
Journaling has no account and makes no network connections.

On first launch the app asks the user to choose a folder for their notes (the app is sandboxed and uses a security-scoped bookmark). Please choose any folder, for example Documents, or create a new one. Today's page then opens and you can start typing.

Settings (⌘,) let you choose the language, Day or Night appearance, and the notes folder.

Useful shortcuts: ⌘N new note, ⌘B/⌘I/⌘U bold/italic/underline, ⌘0 tracker, ⌘E export as PDF, ⌘, settings (language, notes folder).
```

### Version release

"Manually release this version", so you choose the launch day.

## 6. Build upload

1. In Xcode, open `Journal.xcodeproj` → target Journal → Signing & Capabilities → pick your Team.
2. Product → Archive.
3. Organizer → Distribute App → App Store Connect → Upload.
4. Once processed (about 15 min), select the build on the version page → Add for Review → Submit.

Before each new upload, bump `CURRENT_PROJECT_VERSION` (build number), and `MARKETING_VERSION` for a new version.
