# Kalam v2.0 Documentation

Complete guide to using, customizing, and building **Kalam (كلام)** on iOS.

---

## Table of Contents
1. [Word Vault & Pronunciations](#1-word-vault--pronunciations)
2. [Gemini AI Spell-Checker Setup (Free Tier)](#2-gemini-ai-spell-checker-setup-free-tier)
3. [Robot Pronunciation & Custom Voice Clips](#3-robot-pronunciation--custom-voice-clips)
4. [Timed 5-Word Quiz Sprints & Study Again List](#4-timed-5-word-quiz-sprints--study-again-list)
5. [Egyptian Animal Mystery Packs & Collection](#5-egyptian-animal-mystery-packs--collection)
6. [Daily Streaks, Reminders & Custom App Icons](#6-daily-streaks-reminders--custom-app-icons)
7. [Screen Time App Lock & Unlock Quiz](#7-screen-time-app-lock--unlock-quiz)
8. [Widgets & Deep Links](#8-widgets--deep-links)
9. [Building & Publishing Releases](#9-building--publishing-releases)

---

## 1. Word Vault & Pronunciations
- **CAPS-Stressed English Phonetics:** Every starter word and auto-completed phrase uses intuitive English phonetics with the stressed syllable in **ALL CAPS** (e.g., `AM-lah ay`, `GAZ-mah`, `en-nah-HAR-dah`).
- **Girl & Guy Forms (`♀` / `♂`):** Gendered Egyptian Arabic expressions automatically pair their opposite-gender form directly inside the same flashcard and detail card, with its own 1-tap speaker button.
- **Vault Filters:** Filter by **All**, **Study Again**, **Learning**, or **Mastered**, plus category chips and live search across Franco-Arabic, Arabic script, pronunciation, and English meaning.
- **Spell-Check My Vault:** Open **Customize → Spell-Check All My Words** to audit your entire Vault against the Egyptian Arabic dictionary (and Gemini AI if configured).

---

## 2. Gemini AI Spell-Checker Setup (Free Tier)
Kalam includes a 240+ word offline Egyptian Arabic dictionary plus online fallback, and supports **Google Gemini Flash** (free tier) for near-native Cairene Egyptian Arabic spell-checking:

1. Visit **[aistudio.google.com/apikey](https://aistudio.google.com/apikey)** and create a free personal API key.
2. Open **Kalam → Customize → AI Egyptian Arabic Spell-Checker (Gemini)**.
3. Paste your API key (stored securely in your iPhone's **iOS Keychain**, never committed to git or shared).
4. Tap **Test Gemini Connection** to verify.
5. Now, whenever you tap **Auto-Complete Flashcard** in Quick Add, Gemini verifies your Egyptian Arabic spelling, generates vocalized *harakat* for the Robot Voice, fills Girl/Guy counterparts, and presents **2–4 selectable "Did You Mean?" options** whenever your input is ambiguous. If you are offline, Kalam automatically falls back to its built-in dictionary.

---

## 3. Robot Pronunciation & Custom Voice Clips
- **Robot Pronunciation:** Tap any speaker icon (Vault, Word Detail, Flashcards, Dialogues, or Animal Cards) for instant on-device Arabic TTS in **Normal** or **Slow** speed.
- **Best Egyptian Accent Tip:** On your iPhone, go to **Settings → Accessibility → Spoken Content → Voices → Arabic** and download an **Arabic (Egypt)** enhanced voice. Kalam automatically prefers `ar-EG` when installed and feeds vocalized Egyptian Arabic (*harakat*) for accurate vowel pronunciation.
- **Custom Recordings:** Tap **Record** on any word card to save a native speaker clip (`.m4a`) inside the shared App Group container—custom recordings are always preserved alongside the robot voice.

---

## 4. Timed 5-Word Quiz Sprints & Study Again List
Launch a **5-Word Quiz Sprint** from any **Quiz Notification** or the **⚡ 5-Word Quiz** button on the **Practice** tab.

### Selectable Modes (`Customize → 5-Word Quiz Mode`)
- **Mix All:** Combines Listen & Pick, Multiple Choice (AR ↔ EN), and Type-In with 3 hearts.
- **Listen & Pick:** Plays the audio with text hidden until you answer (ear training).
- **5-Word Speed Match:** Match 5 Egyptian Arabic tiles to 5 shuffled English meanings before time runs out.
- **Type the Franco:** Forgiving Franco-Arabic recall (`7`/`h`, `3`/`a`, `2`/`'`, `ee`/`i`, `oo`/`u` accepted).
- **3-Heart Arcade:** Rapid-fire 5-word challenge with 3 hearts for **2× Bonus XP**.

### Timer, XP Penalties & Study Again
- Configure the countdown timer (`30s`, `45s`, `60s`, or `90s`) in **Customize**.
- Wrong answers (**−10 XP**, or **−5 XP** on Speed Match) and running out of time (**−15 XP**) deduct XP (never below 0) and automatically flag missed words as **Study Again**.
- **Study Again** words are heavily prioritized in future quizzes, flashcards, and widgets until you answer them correctly **2 times in a row**.

---

## 5. Egyptian Animal Mystery Packs & Collection
Open **Customize → Collectible Egyptian Animal Cards**:
- **1-Card Mystery Packs:** Spend **1,000 XP** to rip open a 1-card pack.
- **Pure Odds (No Pity System):**
  - **Common (78%):** 10 everyday animals—**`2otta` (Cat)** and **`Kalb` (Dog)** carry **3× weight** as the most common pulls.
  - **Rare (16%):** 9 desert & Nile animals (`Gamal`, `7osan`, `Ta3lab`, `Ghazal`, etc.).
  - **Legendary (5%):** 9 fierce/iconic animals (`Asad`, `Temsa7`, `Sa2r`, `Nisr`, `2ersh`, etc.).
  - **Ultra Legendary (1%):** 5 mythic Egyptian icons (`Abu el Houl`, `Go3ran Zahabi`, `Ibn Awa`, `3an2a2`, `2otta Far3oneya`).
  - **✨ Foil Variety (10% independent roll):** Any pulled card can drop as an animated holographic Foil!
- **My Cards Collection Page:** Browse all 33 cards with rarity/Foil filters, silhouette placeholders, 3D card flip (Egyptian culture note + Robot Voice), 1-tap **Add to Flashcard Vault**, and **Equip as Streak Mascot** (shows on your **Kalam Streak** widget!).

---

## 6. Daily Streaks, Reminders & Custom App Icons
- **Daily Streak Goal:** Set 3–20 reviews/day in **Customize → Streak & Reminders**.
- **Streak Saver Reminder:** Schedules an evening nudge that automatically cancels for today as soon as you hit your daily goal. Earn a **Streak Freeze (`🧊`)** every 7 days.
- **Prize Vault:** Unlock 4 custom gradient Home Screen app icons (*Midnight Nile*, *Sahara Gold*, *Cairo Neon*, *Royal Pharaoh*) and 3 exclusive color themes (*Twilight Rose*, *Emerald Oasis*, *Royal Lapis*) via streaks or XP.

---

## 7. Screen Time App Lock & Unlock Quiz
Apple restricts the native `com.apple.developer.family-controls` entitlement to approved paid developer accounts (which cannot be signed via SideStore). Kalam provides a **100% SideStore-compatible App Lock** powered by iOS Shortcuts Personal Automations:

1. Configure guarded apps, **Words to Unlock** (1–5), **Unlock Duration** (5–60 min), **Quiz Style**, **Active Hours**, and **Daily Emergency Passes** in **Customize → Screen Time App Lock**.
2. Open Apple's **Shortcuts** app → **Automation** → **`+`** → **App** → pick Instagram / TikTok / etc. → **Is Opened** → **Run Immediately**.
3. Add Action → search **Kalam** → choose **Check App Lock & Quiz** (or **Open URLs** with the copied `kalam://app-lock?app=Instagram` link).

---

## 8. Widgets & Deep Links
- **Kalam Word Widget:** Auto-hides English by default (tap the eye icon to reveal; resets to hidden on **Next** / **Mastered**). Tapping the widget opens `kalam://word/<uuid>` straight to that word's detail card.
- **Kalam Streak Widget:** Displays your streak, daily progress ring/bar, XP, freezes, and equipped animal mascot. Tapping opens `kalam://practice`.
- **Supported URL Schemes:**
  - `kalam://word/<uuid>` — Open a specific word card
  - `kalam://practice` — Jump to Flashcards
  - `kalam://quick-add` / `kalam://quick-add?record=1` — Open Quick Add (optionally auto-recording)
  - `kalam://app-lock?app=<AppName>` — Trigger App Lock Quiz if cooldown expired

---

## 9. Building & Publishing Releases
- `./scripts/build_ipa.sh` — Builds an unsigned Release `.xcarchive` and packages `build/Kalam.ipa` with embedded App Group entitlements for SideStore/AltStore.
- `./scripts/publish.sh <version> "<notes>"` — Bumps `MARKETING_VERSION` & `CURRENT_PROJECT_VERSION`, builds `Kalam.ipa`, updates `source.json`, commits & pushes to `origin/main`, and uploads the GitHub Release.
