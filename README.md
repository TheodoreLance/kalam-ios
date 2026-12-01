<p align="center">
  <img src="assets/icon.png" width="110" height="110" alt="Kalam App Icon" style="border-radius: 24px;" />
</p>

<h1 align="center">Kalam (كلام) — Egyptian Arabic Learning App</h1>

<p align="center">
  <strong>Native SwiftUI iPhone app (iOS 17+) for learning spoken Egyptian Arabic (<em>Masri</em>)</strong><br/>
  Interactive Widgets • Timed 5-Word Quizzes • Gemini AI Spell-Checker • Collectible Animal Cards • App Lock Quiz
</p>

<p align="center">
  <a href="DOCS.md"><strong>Full Documentation (DOCS.md)</strong></a> •
  <a href="https://github.com/TheodoreLance/kalam-ios/releases/latest"><strong>Latest Release (.ipa)</strong></a> •
  <a href="ROADMAP_V2_1.md"><strong>v2.1 Roadmap</strong></a>
</p>

---

## Screenshots

<p align="center">
  <img src="assets/screenshots/vault.png" width="22%" alt="Kalam Word Vault" />
  <img src="assets/screenshots/practice.png" width="22%" alt="Flashcards & 5-Word Quiz" />
  <img src="assets/screenshots/quick-add.png" width="22%" alt="Quick Add & AI Spell-Checker" />
  <img src="assets/screenshots/app-lock.png" width="22%" alt="App Lock Unlock Quiz" />
</p>

---

## What's New in v2.1

- **Dedicated Cards & XP Tab (Dialogues Removed):** Browse your XP balance, Daily Hearts, 1-Card Egyptian Animal Mystery Packs, and **My Cards** collection in its own top-level **Cards** tab, completely separate from **Settings**.
- **Animal Cards Polish:** Fixed tapping collected cards in My Cards to open the full 3D flip inspection sheet, added solid-black silhouettes for unowned cards so animal faces stay hidden until pulled, and locked front and back card heights for smooth 3D flips.
- **Smooth Non-Sticky Flashcards:** Fixed the flip animation glitch when advancing to the next flashcard, and added a 3-dot **Mastery Progress (`1/3`, `2/3`, `Mastered`)** indicator right on the card.
- **Clear Know It to Mastered Progression + Mastery Decay:** Marking **Know It** or answering correctly in quizzes **3 times in a row** promotes a word to **Mastered**. If a Mastered word goes unreviewed for your configured window (default **14 days**; selectable 7 / 14 / 30 days in Settings), it automatically moves back to **Learning**.
- **Learning Filter = Seen Words Only:** The Vault's **Learning** filter now displays only words you have actually seen in flashcards or quizzes.
- **Daily Quiz Hearts & Card-Loss Stakes:** Start with **3 Daily Hearts**. Missing your daily goal deducts 1 Heart; reaching 0 Hearts releases 1 random collected Animal Card and resets your Hearts to 3. Completing your daily goal protects your Hearts and restores +1 Heart up to 3.
- **Grouped Settings Sub-Pages:** Settings is now cleanly organized into 6 dedicated sub-pages (**Appearance & Icons**, **Study & Quizzes**, **Streaks & Notifications**, **App Lock & Focus**, **AI & Dictionary**, and **Data & Widgets**).
- **Gemini AI Spell-Checker, Timed 5-Word Quizzes, App Lock Quiz & Interactive Widgets:** Includes native Cairene Egyptian Arabic spell-checking via Gemini Flash (Keychain-stored API key + offline fallback), silent background iOS Shortcuts App Lock checks, on-device Arabic TTS + custom voice recordings, and interactive Home/Lock Screen widgets.

---

## 1-Tap Install & Updates via SideStore / AltStore

1. Open **SideStore** (or **AltStore**) on your iPhone -> go to **Sources** -> tap **`+`**.
2. Add this Source URL:
   ```text
   https://raw.githubusercontent.com/TheodoreLance/kalam-ios/main/source.json
   ```
3. Tap **Kalam** -> **Install** (choose **Keep App Extensions** when prompted so widgets work).
4. Future updates appear automatically when you pull to refresh in SideStore.

---

## Build & Publish From Source (Mac)

```bash
# Build unsigned Kalam.ipa (with App Group entitlements for SideStore/AltStore)
./scripts/build_ipa.sh

# Bump version, archive, update source.json, commit, push, and create GitHub Release
./scripts/publish.sh 2.1.0 "Release notes here"
```

See **[DOCS.md](DOCS.md)** for full setup guides (Gemini AI API key, Screen Time Shortcuts Automation, Arabic Voice installation, and architecture notes).

---

## Credits & Attribution
- **Open-Source Cartoon Animal Artwork:** [OpenMoji](https://openmoji.org/) (CC BY-SA 4.0).
