# Journaling

A tiny macOS app for daily journaling, inspired by the Midori MD notebook: cream dot-grid paper, a three-box header, and nothing else in the way.

## Features

- Opens straight on today's page, ready to type.
- Midori-style header: two free tag boxes and the date.
- Minimal formatting: bold (⌘B), italic (⌘I), underline (⌘U), strikethrough (⇧⌘X), also from a small bar that appears over selected text.
- Several notes per day (⌘N). The first one is tagged `Daily life`.
- Year tracker for `Daily life` notes: days written, average length, current streak.
- Browse notes by tag.
- Live character and word count.
- Light mode (cream paper) and dark mode (black paper, cream ink).
- Interface in English, French, German, Italian, Spanish, Portuguese, Japanese and Chinese (Settings, ⌘,).

## Build

Requires macOS 14+ and the Swift toolchain (Xcode or the Command Line Tools).

```sh
./build.sh
open build/Journal.app
```

## Where notes live

Notes are plain Markdown files in `~/journaling/`, one per note:

```
~/journaling/2026-12-03.md      # first note of the day
~/journaling/2026-12-03-2.md    # second note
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
