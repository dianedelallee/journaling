# Journaling

A tiny app for daily journaling on Mac, iPhone and iPad, inspired by the Midori MD notebook: cream dot-grid paper, a three-box header, and nothing else in the way.

## Features

- Opens straight on today's page, ready to type.
- Midori-style header: two free tag boxes and the date.
- Minimal formatting: bold (⌘B), italic (⌘I), underline (⌘U), strikethrough (⇧⌘X), also from a small bar that appears over selected text.
- Several notes per day (⌘N). The first one is tagged `Daily life`.
- Year tracker for `Daily life` notes: days written, average length, current streak.
- Browse notes by tag.
- Export a note or the tracker as an A5 PDF (⌘E).
- Live character and word count.
- Day mode (cream paper) and night mode (black paper, cream ink): choose in Settings or follow the system.
- Three fonts for notes: modern (Helvetica Neue), handwriting (Noteworthy) or typewriter (American Typewriter).
- Journaling Plus, optional one-time in-app purchases: daily reminder with a question of the day (shown on today's empty page), an app lock (Face ID, Touch ID or password), and sync with iCloud (the notes move to the app's iCloud Drive folder, *iCloud Drive › Journaling*; see `Shared/CloudSync.swift`). Products are defined in `Resources/Journal.storekit` for local testing.
- Interface in English, French, German, Italian, Spanish, Portuguese, Japanese and Chinese (Settings, ⌘,).

## Build

Requires macOS 14+ and Xcode. Open `Journal.xcodeproj` (not the folder) and run with ⌘R; the scheme uses `Resources/Journal.storekit` to test purchases.

```sh
./build.sh
open build/Journal.app
```

Code layout: `Sources/Journal/Shared/` holds the platform-neutral code (notes, store, theme, languages, page, tracker and tag views, purchases); `Sources/Journal/macOS/` holds the Mac app (window, menus, settings, text editor, PDF export) and `Sources/Journal/iOS/` the iPhone and iPad app (split view, settings sheet, text editor with a formatting bar above the keyboard, PDF export through the share sheet). The project has two targets, `Journal` (Mac) and `Journal iOS`, with the same bundle ID so purchases are shared.

To run on iPhone or iPad, pick the `Journal iOS` scheme and a simulator or your device in Xcode, then ⌘R. On iOS, notes live in the app's Documents folder, visible in the Files app under *Journaling*.

`build.sh` makes a sandboxed, ad-hoc signed app for local use. The icon is drawn by `scripts/make-icon.swift`. Store material (submission texts, screenshots, app preview video) is in `appstore/`, and the support and privacy pages are in `docs/`.

## Where notes live

On first launch the app asks for a folder (it runs in the App Sandbox, so it can only use a folder you pick). You can change it later in Settings (⌘,). Notes are plain Markdown files, one per note:

```
2026-12-03.md      # first note of the day
2026-12-03-2.md    # second note
```

Each file starts with the two tags, followed by the text:

```markdown
---
tag1: Daily life
tag2: Sport
---

A **calm** day, with a <u>long</u> walk.
```

Formatting is stored as `**bold**`, `<i>italic</i>`, `<u>underline</u>` and `~~strikethrough~~`.
