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
• Three fonts for your notes: modern, handwriting or typewriter
• Available in English, French, German, Italian, Spanish, Portuguese, Japanese and Chinese

Your notes are yours. They are saved as plain Markdown files in a folder you choose, so you can read them with any app, back them up or sync them with iCloud Drive. No account, no tracking, no network.

Journaling Plus, optional one-time purchases (no subscription):
• Reminders & daily questions: a gentle reminder at the time you choose, and a question on today's empty page
• App lock: unlock the app with Face ID, Touch ID or your password
• Sync with iCloud: the same notes on your Mac, iPhone and iPad, kept as plain files in iCloud Drive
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
• Trois polices pour vos notes : moderne, manuscrite ou machine à écrire
• Disponible en français, anglais, allemand, italien, espagnol, portugais, japonais et chinois

Vos notes vous appartiennent. Elles sont enregistrées en fichiers Markdown dans le dossier de votre choix : lisibles avec n'importe quelle app, faciles à sauvegarder ou à synchroniser avec iCloud Drive. Pas de compte, pas de suivi, pas de réseau.

Journaling Plus, des achats uniques facultatifs (sans abonnement) :
• Rappels et questions du jour : un rappel à l'heure de votre choix, et une question sur la page du jour encore vide
• Verrouillage de l'app : déverrouillez l'app avec Face ID, Touch ID ou votre code
• Synchronisation iCloud : les mêmes notes sur votre Mac, iPhone et iPad, en fichiers simples dans iCloud Drive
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

Upload in order 1 → 7 (5 is the day / night split, 6 the handwriting font, 7 sync between Mac and iPhone):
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

Useful shortcuts: ⌘N new note, ⌘B/⌘I/⌘U bold/italic/underline, ⌘0 tracker, ⌘E export as PDF, ⌘, settings (font, day / night, language, notes folder, Journaling Plus).

In-app purchases: Journaling Plus (Settings → bottom) sells three one-time extras, "Sync with iCloud", "Reminders & daily questions" and "App lock". Sync moves the notes to the app's iCloud Drive folder (iCloud Drive › Journaling); test it with an Apple Account signed in to iCloud with iCloud Drive on. Writing and every other feature are free. The lock hides the app behind Face ID, Touch ID or the device password; it does not encrypt the files. Purchases can be restored from the same screen.
```

### Version release

"Manually release this version", so you choose the launch day.

## 6. In-app purchases (Journaling Plus)

### Before you can sell

1. **Business → Agreements**: sign the **Paid Applications** agreement, then fill in bank account and tax forms. In-app purchases stay unavailable until its status is *Active*.
2. Apply to the **App Store Small Business Program** (15% commission instead of 30%): https://developer.apple.com/app-store/small-business-program/

### Create the products

App → **Monetization → In-App Purchases → +**, type **Non-Consumable**. The IDs must match the code exactly.

| Reference name | Product ID | Price | Sell now? |
|---|---|---|---|
| Reminders | `com.dianedelallee.journaling.reminders` | CHF 2 | Yes |
| Lock | `com.dianedelallee.journaling.lock` | CHF 2 | Yes |
| Sync | `com.dianedelallee.journaling.sync` | CHF 5 | Yes (tested on Mac + iPhone). |

For each product, set the price in Switzerland (CHF); App Store Connect fills in the other countries. Then add:

| Field | EN | FR |
|---|---|---|
| Reminders, display name (35) | Reminders & daily questions | Rappels et questions du jour |
| Reminders, description (55) | A daily reminder and a question to start writing. | Un rappel par jour et une question pour écrire. |
| Lock, display name | App lock | Verrouillage de l’app |
| Lock, description | Lock the app with Face ID, Touch ID or your passcode. | Verrouillez l’app avec Face ID, Touch ID ou votre code. |
| Sync, display name | Sync with iCloud | Synchronisation iCloud |
| Sync, description | Your notes on Mac, iPhone and iPad, synced by iCloud. | Vos notes sur Mac, iPhone et iPad, via iCloud. |

- **Family Sharing:** your choice, per product. Turning it on is a nice gesture and can't be undone.
- **Review screenshot** (required for each product): a screenshot of Settings showing Journaling Plus with its three cards. Take it from the app run in Xcode (⌘R), where the prices show.
- **Review notes:** "Settings (⌘,) → Journaling Plus. Buy, then toggle on."

### Submit them with the app

The first in-app purchases must be submitted **with a version**: on the version page, section *In-App Purchases*, select the products (Sync, Reminders, Lock) before *Add for Review*.

### App Privacy

Nothing changes: purchases go through Apple, and the app collects no data. Keep **Data Not Collected**.

### Test before submitting

`Resources/Journal.storekit` holds the three products with test prices. The shared scheme points to it:
1. In Xcode, check **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration** shows `Journal.storekit`. If it shows *None*, select it there.
2. Run the app (⌘R), open Settings and buy: no money is charged.
3. **Debug → StoreKit → Manage Transactions** lets you delete or refund a purchase, to check that the extra turns itself off.

## 7. Build upload

1. In Xcode, open `Journal.xcodeproj` → target Journal → Signing & Capabilities → pick your Team.
2. Product → Archive.
3. Organizer → Distribute App → App Store Connect → Upload.
4. Once processed (about 15 min), select the build on the version page → Add for Review → Submit.

Before each new upload, bump `CURRENT_PROJECT_VERSION` (build number), and `MARKETING_VERSION` for a new version.

## 8. iPhone and iPad

The iOS app is the `Journal iOS` target in the same project, with the same bundle ID (`com.dianedelallee.journaling`). That makes it a **universal purchase**: one App Store record, and the extras bought on the Mac also unlock on iPhone and iPad (and the other way round).

1. App Store Connect → the Journaling app → in the left column, next to the platforms, click **+ → iOS**. This adds an *iOS App 1.0* version to the same record.
2. On the iOS version page, reuse the promotional text, keywords and URLs from section 5 (in the promotional text, "for your Mac" becomes "for your iPhone and iPad" / "pour votre iPhone et iPad"). Use this description and these review notes:

**Description EN**

```
Journaling is a quiet place to write every day.

Open the app and today's page is already there, on cream dot-grid paper inspired by Japanese notebooks. Two small tag boxes and the date sit at the top of the page, like in a paper journal. Nothing else gets in the way.

• Today's page, ready the moment you open the app
• Several notes per day, each with two tags
• Just enough formatting: bold, italic, underline, strikethrough, right above the keyboard
• A year tracker that fills in as you write your daily notes, with your streak and average length
• Find any note by tag
• Export a note or your tracker as an A5 PDF, ready to print or share
• Live character and word count
• Day or night: cream paper or black paper, your choice in Settings
• Three fonts for your notes: modern, handwriting or typewriter
• Available in English, French, German, Italian, Spanish, Portuguese, Japanese and Chinese

Your notes are yours. They are plain Markdown files on your device, in the Files app under Journaling. No account, no tracking.

Journaling Plus, optional one-time purchases (no subscription):
• Sync with iCloud: the same notes on your iPhone, iPad and Mac, kept as plain files in iCloud Drive
• Reminders & daily questions: a gentle reminder at the time you choose, and a question on today's empty page
• App lock: unlock the app with Face ID, Touch ID or your passcode
```

**Description FR**

```
Journaling est un endroit calme pour écrire chaque jour.

Ouvrez l'app : la page du jour est déjà là, sur un papier crème à points inspiré des carnets japonais. Deux petites cases pour vos tags et la date en haut de la page, comme dans un vrai carnet. Rien d'autre ne vient vous distraire.

• La page du jour, prête dès l'ouverture
• Plusieurs notes par jour, chacune avec deux tags
• Juste ce qu'il faut de mise en forme : gras, italique, souligné, barré, juste au-dessus du clavier
• Un tracker annuel qui se remplit au fil de vos notes du quotidien, avec votre série et la longueur moyenne
• Retrouvez chaque note par tag
• Exportez une note ou votre tracker en PDF A5, prêt à imprimer ou à partager
• Nombre de caractères et de mots en direct
• Jour ou nuit : papier crème ou papier noir, au choix dans les réglages
• Trois polices pour vos notes : moderne, manuscrite ou machine à écrire
• Disponible en français, anglais, allemand, italien, espagnol, portugais, japonais et chinois

Vos notes vous appartiennent. Ce sont des fichiers Markdown sur votre appareil, dans l'app Fichiers, dossier Journaling. Pas de compte, pas de suivi.

Journaling Plus, des achats uniques facultatifs (sans abonnement) :
• Synchronisation iCloud : les mêmes notes sur votre iPhone, iPad et Mac, en fichiers simples dans iCloud Drive
• Rappels et questions du jour : un rappel à l'heure de votre choix, et une question sur la page du jour encore vide
• Verrouillage de l'app : déverrouillez l'app avec Face ID, Touch ID ou votre code
```

**Review notes (iOS)**

```
Journaling has no account. Today's page opens at launch; just start typing.

The list of notes, tags and the tracker opens with the button at the top left; the ⋯ menu at the top right has New note, Today, Export PDF and Settings.

Notes are plain Markdown files in the app's Documents folder (Files app → On My iPhone → Journaling).

In-app purchases: Settings → Journaling Plus sells three one-time extras, "Sync with iCloud", "Reminders & daily questions" and "App lock". Writing and every other feature are free. Sync moves the notes to the app's iCloud Drive folder (iCloud Drive › Journaling); test it with an Apple Account signed in to iCloud with iCloud Drive on. The lock uses Face ID, Touch ID or the device passcode; it does not encrypt the files. Purchases can be restored from the same screen.
```
3. Screenshots, in `appstore/screenshots-ios/`:
   - iPhone 6.9" (1320 × 2868): `iphone/en` and `iphone/fr`, in order 1 → 5.
   - iPad 13" (2064 × 2752): `ipad/en` and `ipad/fr`, in order 1 → 5.
   - App preview, iPhone 6.9" (optional, 886 × 1920, about 22 s): `appstore/preview/iphone-en.mp4` and `iphone-fr.mp4`. Recorded from the app itself.
4. In-app purchases: nothing to create, the products already belong to the app. Attach all three (Sync, Reminders, Lock) to the first iOS version, like on the Mac.
5. App Privacy: unchanged (no data collected).
6. Build: in Xcode, pick the `Journal iOS` scheme and **Any iOS Device (arm64)**, set your Team under target Journal iOS → Signing & Capabilities, then Product → Archive → Distribute App → App Store Connect → Upload.

Before submitting, test on a real iPhone: a sandbox purchase (Settings → Developer → Sandbox Apple Account), the Face ID lock, and a reminder notification.

## 9. Version 1.1 (build 3)

In App Store Connect: on the app page, next to the platform (macOS App, then iOS App), click **+** and enter **1.1**. Screenshots, description and keywords are copied from 1.0. Fill in "What's New", pick build **1.1 (3)**, then Add for Review.

### What's New in This Version

EN:
```
Choose the size of your text: small, medium or large, in Settings → Writing. The dot grid follows, so your lines stay neatly on the page.
```

FR:
```
Choisissez la taille du texte : petite, moyenne ou grande, dans Réglages → Écriture. La grille de points suit, pour que vos lignes restent bien alignées.
```
