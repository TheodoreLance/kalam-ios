<p align="center">
  <img src="assets/icon.png" width="110" height="110" alt="Kalam App Icon" style="border-radius: 24px;" />
</p>

<h1 align="center">Kalam (كلام) — Egyptian Arabic Learning App</h1>

<p align="center">
  <strong>Native SwiftUI iPhone app (iOS 17+) for learning spoken Egyptian Arabic (<em>Masri</em>)</strong><br/>
  Interactive Widgets • Timed 5-Word Quizzes • Gemini AI Spell-Checker • Collectible Animal Cards • App Lock Quiz
</p>

<p align="center">
  <a href="DOCS.md"><strong>📖 Full Documentation (DOCS.md)</strong></a> •
  <a href="https://github.com/TheodoreLance/kalam-ios/releases/latest"><strong>⬇️ Latest Release (.ipa)</strong></a> •
  <a href="ROADMAP_V2.md"><strong>🗺️ v2.0 Architecture</strong></a>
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

## What's New in v2.0

- **✨ Gemini AI Egyptian Arabic Spell-Checker & Auto-Completer:** Paste a free Google AI Studio API key (saved securely in iOS Keychain) for native Cairene Egyptian Arabic spell-checking, vocalized *harakat* for TTS, CAPS-stressed phonetics, Girl/Guy counterparts, and **2–4 selectable "Did You Mean?" options** whenever unsure—with automatic offline fallback.
- **⏱️ Timed 5-Word Quiz Sprints, XP Penalties & "Study Again" List:** Choose from **Mix All**, **Listen & Pick**, **5-Word Speed Match**, **Type the Franco**, or **3-Heart Arcade**. Every sprint runs on a configurable countdown timer—wrong answers and timeouts deduct XP (floored at 0) and automatically flag missed words into your **Study Again** priority list.
- **🐾 1-Card Egyptian Animal Mystery Packs & "My Cards" Collection:** Spend **1,000 XP** to rip a 1-card collectible trading card pack featuring 33 authentic Egyptian Arabic animals with open-source cartoon artwork (**78% Common** with Cat & Dog 3× weighted, **16% Rare**, **5% Legendary**, **1% Ultra Legendary**, plus an independent **10% ✨ Foil** chance—pure odds, no pity). Equip your favorite animal as your **Streak Widget Mascot**!
- **🔒 Screen Time App Lock & Unlock Quiz:** Lock distracting apps (Instagram, TikTok, YouTube, etc.) behind a customizable Arabic quiz via 30-second iOS Shortcuts Automations (100% SideStore-compatible).
- **🔊 On-Device Arabic Robot TTS + Custom Voice Clips:** Hear every word in Normal or Slow Egyptian Arabic (`ar-EG` with vocalized *harakat*) while keeping custom recorded voice clips right alongside it.
- **♀/♂ Auto-Paired Girl & Guy Forms:** Gendered Egyptian Arabic phrases (`3amla eh` ↔ `3amel eh`, `Ba7ebik` ↔ `Ba7ebak`, `Enty gamila` ↔ `Enta gamil`) live together on the same flashcard.
- **📱 Interactive Home Screen & Lock Screen Widgets:**
  - **Kalam Word Widget (Small, Medium, Large, Lock Screen):** Auto-hides English by default (tap the eye icon to reveal), lets you tap **Next** or **Mastered** right from your Home Screen, and tapping the widget opens **that exact word** in Kalam.
  - **Kalam Streak Widget (Small, Medium, Lock Screen):** Live `🔥` streak counter, daily goal ring, XP, Streak Freezes (`🧊`), and your equipped Animal Mascot.

---

## 1-Tap Install & Updates via SideStore / AltStore

1. Open **SideStore** (or **AltStore**) on your iPhone → go to **Sources** → tap **`+`**.
2. Add this Source URL:
   ```text
   https://raw.githubusercontent.com/TheodoreLance/kalam-ios/main/source.json
   ```
3. Tap **Kalam** → **Install** (choose **Keep App Extensions** when prompted so widgets work!).
4. Future updates appear automatically when you pull to refresh in SideStore.

---

## Build & Publish From Source (Mac)

```bash
# Build unsigned Kalam.ipa (with App Group entitlements for SideStore/AltStore)
./scripts/build_ipa.sh

# Bump version, archive, update source.json, commit, push, and create GitHub Release
./scripts/publish.sh 2.0.0 "Release notes here"
```

See **[DOCS.md](DOCS.md)** for full setup guides (Gemini AI API key, Screen Time Shortcuts Automation, Arabic Voice installation, and architecture notes).

---

## Credits & Attribution
- **Open-Source Cartoon Animal Artwork:** [OpenMoji](https://openmoji.org/) (CC BY-SA 4.0).
