# Kalam v2.0 Roadmap & Planned Changes

This document tracks planned features and architectural plans for **Kalam v2.0**. Items here are **not yet implemented**—add new ideas anytime and we will build them together when ready.

---

## 1. Gemini AI Egyptian Arabic Spell-Checker & Auto-Completer (Option 1)

**Goal:** Replace hit-or-miss offline/MyMemory lookups with a fast, accurate, Egyptian Arabic (*Masri*) AI spell-checker powered by **Google Gemini Flash** (free tier via Google AI Studio), while keeping the offline dictionary as an automatic fallback when there is no internet connection.

### User Flow
1. **One-Time Setup (`Customize → AI Spell-Checker`):**
   - Paste a free Google AI Studio Gemini API key (saved locally in iOS Keychain / secure settings, never hardcoded or pushed to GitHub).
   - Toggle **"Use Gemini AI for Auto-Complete & Spell-Check"** (On when key is saved).
   - **"Test Connection"** button to confirm the key works.
   - Optional model selector (default: Gemini Flash for speed & free tier).

2. **Quick Add / Edit Word (`WordEditorSheet`):**
   - User types how a word sounds (even rough Franco-Arabic like `"we7eshtini"` or `"ma-khad-da"`) and/or what it means.
   - Tapping **Auto-Complete Flashcard** sends a structured JSON prompt to Gemini Flash tuned specifically for **Cairene Egyptian Arabic**:
     - Verifies & spell-checks the Franco-Arabic spelling (`7`, `3`, `2`, `kh`, `gh`).
     - Returns accurate **Egyptian Arabic script** AND **vocalized Arabic (*harakat*)** for the Robot TTS voice so vowels sound natural.
     - Generates clear **CAPS-stressed English phonetics** (e.g. `wah-hash-TEE-nee`).
     - Auto-fills **Girl / Guy counterpart** (`♀`/`♂`) when the word is gendered.
     - Assigns **Category** & short cultural/usage **Notes**.
     - **Confidence & "Did You Mean?" Options:** If the input is ambiguous or could mean 2–3 different Egyptian Arabic words, Gemini returns a ranked list of **2–4 selectable options** (each playable with the Robot Voice!) instead of guessing blindly.

3. **Vault Auditor (`Spell-Check All My Words`):**
   - Adds a **"Check with Gemini AI"** button for any custom/unverified word (or batch-check selected words) so you can verify your entire vocabulary against authentic spoken Egyptian Arabic.

### Technical Plan (When Ready to Build)
- **New Service:** `Kalam/Services/GeminiDictionaryService.swift`
  - Calls `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent` with `responseMimeType: "application/json"` and a strict JSON schema (`status`, `primary`, `alternatives[]`, `vocalizedArabic`).
  - Stores API key securely in iOS Keychain (`KeychainHelper`), never in git.
  - Graceful fallback to `WordAutoCompleter` offline dictionary on network error, missing key, or rate limit.
- **Model Upgrade (Lightweight SwiftData Migration):**
  - Add optional `var vocalizedArabicScript: String = ""` to `VocabWord` so AI-generated *harakat* automatically power `AudioManager.speakArabic(...)` for every custom word.
- **UI Updates:**
  - `ProgressViewTab.swift`: Add **AI Spell-Checker (Gemini)** settings section (API key field, Test button, clear link/instructions to get a free key at Google AI Studio).
  - `WordEditorSheet.swift`: Show `✨ Gemini Egyptian Arabic Verified` badge and render Gemini's ranked alternatives in the existing **"Did You Mean?"** picker.
  - `VaultSpellCheckSheet`: Hook **"Check Online"** to use Gemini when configured (falling back to MyMemory/Wiktionary if no key is set).

---

## 2. Timed Quick Quizzes with XP Penalties & "Study Again" Priority List

**Goal:** Raise the stakes on 5-Word Quiz Sprints so they feel sharper and automatically drill weak words until you actually know them.

### User Flow
1. **Countdown Timer on All Quick Quizzes:**
   - Every 5-Word Quiz Sprint mode (not just Speed Match) gets a clean countdown timer (configurable in Settings, e.g., **45s / 60s / 90s**, or per-question timer).
   - Timer turns amber/red in the final 10 seconds with a subtle haptic warning.
2. **XP Penalty for Mistakes & Timeouts:**
   - Getting a question wrong deducts XP (e.g., **−10 XP**, clamped at 0 so XP never goes negative).
   - Running out of time before finishing all 5 words deducts a timeout penalty (e.g., **−15 XP**) and automatically flags all unanswered words as missed.
   - Summary screen clearly shows XP gained vs. XP lost and lists every missed word.
3. **"Study Again" Priority List:**
   - Any word you get wrong or fail to answer before time runs out is automatically added to a **"Study Again"** list (`needsExtraStudy = true` + bumped `difficultyScore` to max priority).
   - **Prioritized Everywhere:**
     - **Future Quick Quizzes & Flashcards:** "Study Again" words are heavily weighted to appear first in upcoming sprints, flashcards, and Home Screen widgets until you answer them correctly (e.g., 2 correct answers in a row clears them from the Study Again list).
     - **Dedicated Filter in Vault:** Add a **"Study Again"** filter chip/segment in the Vault so you can review or drill just your weak words in 1 tap.

### Technical Plan (When Ready to Build)
- **Model Upgrade (`Shared/VocabWord.swift`):**
  - Add `var needsExtraStudy: Bool = false` and `var studyAgainClearStreak: Int = 0` (lightweight SwiftData migration with defaults).
  - Boost `selectionWeight` significantly when `needsExtraStudy == true` so `pickWeightedWord` prioritizes them across Flashcards, Quiz Sprints, Notifications, and Widgets.
- **Settings & XP (`Kalam/Services/AppSettings.swift`):**
  - Add `quizTimerSeconds` preference (default 60s) and `deductXP(_ amount: Int)` helper (floored at 0).
- **UI Updates:**
  - `QuizSprintView` (`MainTabView.swift`): Add live countdown timer across all sprint modes, deduct XP on wrong answers/timeout, mark missed words `needsExtraStudy = true`, and show a "Added to Study Again" recap on the summary screen.
  - `WordVaultView.swift`: Add a **"Study Again"** filter option + badge on flagged words.

---

## 3. Egyptian Animal Mystery Packs (1,000 XP Collectible Cards)

**Goal:** Give XP a super fun sink—spend **1,000 XP** to rip open an **Egyptian Animal Mystery Pack** and collect rarity-tiered cards that teach real Egyptian Arabic animal names and slang/idioms.

### Rarity Tiers & Egyptian Animal Roster
- **Common (78%)** — Everyday animals (warm sand frame). **`2otta` (قطة — Cat)** and **`Kalb` (كلب — Dog)** have **3× weight** inside the Common pool so they are the most common pulls overall!
  - `2otta` (قطة — Cat, most common), `Kalb` (كلب — Dog, most common), `3asfoora` (عصفورة — Bird), `Samaka` (سمكة — Fish), `Farkha` (فرخة — Chicken), `Batta` (بطة — Duck), `Arnab` (أرنب — Rabbit), `Far` (فار — Mouse), `7omar` (حمار — Donkey), `Ba2ara` (بقرة — Cow)
- **Rare (16%)** — Iconic desert & Nile wildlife (Nile teal/blue glow):
  - `Gamal` (جمل — Camel), `7osan` (حصان — Horse), `2ird` (قرد — Monkey), `Sol7efa` (سلحفاة — Turtle), `Ta3lab` (ثعلب — Fox), `Ghazal` (غزال — Gazelle), `Boma` (بومة — Owl), `Dofda3` (ضفدع — Frog), `Deeb` (ديب — Wolf)
- **Legendary (5%)** — Majestic & fierce creatures (radiant gold frame):
  - `Asad` (أسد — Lion), `Nimr` (نمر — Tiger), `Temsa7` (تمساح — Nile Crocodile), `Sa2r` (صقر — Falcon), `Nisr` (نسر — Eagle), `Feel` (فيل — Elephant), `Zorafa` (زرافة — Giraffe), `2ersh` (قرش — Shark), `Te3ban` (تعبان — Snake/Cobra)
- **Ultra Legendary (1%)** — Mythic & royal Egyptian icons (holographic prismatic shimmer!):
  - `Abu el Houl` (أبو الهول — The Sphinx), `Go3ran Zahabi` (جعران ذهبي — Golden Scarab), `Ibn Awa` (ابن آوى — Royal Jackal / Anubis), `3an2a2` (عنقاء — Egyptian Phoenix), `2otta Far3oneya` (قطة فرعونية — Royal Pharaoh Cat)

### Pack Opening, Foil Varieties & Real Trading Card Design
1. **1-Card Mystery Packs (1,000 XP each):**
   - Spend **1,000 XP** in the Prize Vault to rip open a **1-card pack** (swipe-to-tear / tap-to-flip reveal with escalating haptics and rarity glow).
   - **Pure Odds (No Pity System):** Every pull rolls purely against the rarity table (78% Common with 3× Cat/Dog, 16% Rare, 5% Legendary, 1% Ultra Legendary).
2. **Foil Varieties & Duplicates:**
   - Every pull also has a separate **Foil roll** (e.g., **10% chance** for a **Foil / Holographic** variant with animated metallic/rainbow sheen — even a Common Cat or Dog can be pulled as a rare Foil!).
   - Pulling a duplicate increments your card count / star level (★ → ★★ → ★★★) and refunds **200 XP** once maxed out.
3. **Real Trading Card Design + Open-Source Cartoon Artwork:**
   - **Open-Source Cartoon Imagery:** Use crisp open-source flat/cartoon vector illustrations (e.g., OpenMoji / Fluent / Noto vector art — **no generic AI-generated looking imagery**).
   - **Authentic Physical Card Layout:** Styled like a real collectible trading card with a rarity-colored border & corner crest, card number (`#01/33`), framed illustration window with subtle Egyptian geometric pattern, bold **Egyptian Arabic + Franco-Arabic** nameplate, CAPS pronunciation banner, **Foil shimmer** overlay (on Foil cards), and a clean **card back** with the Egyptian slang/idiom fact + **1-tap Robot Voice** + **"Add to My Flashcards"** button.
4. **Dedicated Collection Page ("My Cards") & Mascot Perks:**
   - **Collection Page:** Full grid view of all 33+ animal cards with rarity filter tabs (**All / Common / Rare / Legendary / Ultra Legendary**), completion counter (`X / 33 Collected`), mystery silhouettes for unowned cards, and **tap-to-inspect** (flip card to see full art, star level, Egyptian slang fact, hear Robot Voice, add to flashcards, or equip as Mascot).
   - **Equip a Companion Mascot:** Show your favorite pulled animal next to your streak or on the **Kalam Streak Widget**!
   - **Set Completion Bonuses:** Completing a rarity tier awards bonus Streak Freezes (`🧊`) or an exclusive theme.

### Technical Plan (When Ready to Build)
- **Models (`Shared/AnimalCard.swift`):** Static catalog of 33+ Egyptian animal cards + persisted collection state (`ownedCardIDs`, `cardLevels`, `packsOpenedCount`, `equippedMascotID`) in App Group `UserDefaults` (so widgets can show your equipped mascot!).
- **Pack Shop & Reveal UI (`AnimalPackView` + `AnimalBinderView`):** Accessible right from **Customize → Prize Vault** alongside Custom App Icons & Themes.

---

## 4. Seamless Integration Architecture

### Shared Data & Zero-Data-Loss Migrations
- **`Shared/VocabWord.swift` (SwiftData lightweight migration — all new properties MUST have default values):**
  - `var vocalizedArabicScript: String = ""` (powers accurate Robot TTS for AI-verified custom words)
  - `var needsExtraStudy: Bool = false` (flags missed/timed-out quiz words)
  - `var studyAgainClearStreak: Int = 0` (2 consecutive correct answers clears `needsExtraStudy`)
- **`Shared/ThemeSettings.swift` (`AppGroup.sharedDefaults`):**
  - `quizTimerSecondsKey` (default `60`)
  - `geminiEnabledKey` (default `true` when API key present)
  - `animalCollectionJSONKey`, `equippedMascotIDKey`, `packsOpenedCountKey`
- **Security (`KeychainHelper`):**
  - Store Gemini API key exclusively in iOS Keychain (`kSecClassGenericPassword`, never in UserDefaults or git).
- **Widget Sync:**
  - `KalamStreakWidget` reads `equippedMascotID` from `AppGroup.sharedDefaults` and displays the equipped animal companion alongside the streak flame.
  - `KalamWordWidget` prioritizes `needsExtraStudy` words via boosted `VocabWord.selectionWeight`.

### Planned File Map & Build Hygiene
- **New Files (register cleanly via `project.yml` + `xcodegen` or direct `project.pbxproj` sync):**
  - `Kalam/Services/KeychainHelper.swift` — Secure local storage for Gemini API key
  - `Kalam/Services/GeminiDictionaryService.swift` — Structured JSON Gemini Flash Egyptian Arabic spell-checker
  - `Shared/AnimalCard.swift` — 33-card catalog, rarity/foil RNG engine, and collection persistence
  - `Kalam/Views/Prizes/AnimalCardView.swift` — Physical trading-card UI (front/back flip, foil shimmer, open-source cartoon art)
  - `Kalam/Views/Prizes/AnimalPackShopView.swift` — 1,000 XP 1-card Mystery Pack rip animation & reveal
  - `Kalam/Views/Prizes/AnimalCollectionView.swift` — Dedicated "My Cards" Collection Page with rarity filters & silhouettes
- **Open-Source Cartoon Art Assets:**
  - Bundle crisp, license-clean open-source cartoon vector/PNG assets (e.g., OpenMoji / Fluent Emoji / Noto Emoji) in `Kalam/Assets.xcassets/Animals/` with attribution noted in `README.md`.

### Recommended Implementation Phases
1. **Phase 1 — Data Layer & Migrations:** Add SwiftData default fields (`vocalizedArabicScript`, `needsExtraStudy`, `studyAgainClearStreak`), `KeychainHelper`, and `AnimalCard` catalog/storage.
2. **Phase 2 — Gemini AI Spell-Checker:** Build `GeminiDictionaryService` with strict JSON schema + automatic offline fallback; wire into `WordEditorSheet` and `VaultSpellCheckSheet`.
3. **Phase 3 — Timed Quick Quizzes & Study Again:** Add countdown timer, XP deduction (floored at 0), automatic `needsExtraStudy` flagging, priority weighting, and Vault **Study Again** filter.
4. **Phase 4 — 1-Card Mystery Packs & Collection Page:** Bundle open-source cartoon animal art, build real trading-card UI + Foil shimmer + 1,000 XP pack rip + **My Cards** Collection Page + Streak Widget mascot badge.
5. **Phase 5 — Full QC Pass & Release `v2.0.0`:** Run full QC checklist below, verify clean Release archive, and publish via `./scripts/publish.sh 2.0.0`.

---

## 5. Quality Control (QC) & Verification Checklist

- [ ] **Build & Signing:** `xcodebuild archive` succeeds with 0 errors for both `Kalam` and `KalamWidgets`; no restricted entitlements added (100% SideStore-compatible).
- [ ] **SwiftData Migration Safety:** Existing v1.x database opens with zero crashes, preserving all words, mastery, streaks, and custom `.m4a` recordings.
- [ ] **Gemini AI Spell-Checker QC:**
  - Valid key returns structured Egyptian Arabic JSON, vocalized *harakat*, CAPS phonetics, Girl/Guy counterpart, and 2–4 alternatives when ambiguous.
  - Missing key / airplane mode / API error gracefully falls back to offline dictionary with zero UI freeze or crash.
  - API key is never logged or committed to git.
- [ ] **Timed Quiz & Study Again QC:**
  - Timer counts down cleanly, stops on dismiss/completion (no leaked `Timer`), deducts XP on wrong answer/timeout without going below `0`.
  - Missed/timed-out words appear in Vault **Study Again** filter and surface with high priority in next quiz/flashcard session; 2 consecutive correct answers clears the flag.
- [ ] **Mystery Pack & Collection Page QC:**
  - Cannot open pack with `< 1,000 XP`; opening deducts exactly `1,000 XP` and awards 1 card.
  - Rarity distribution matches 78% Common (3× Cat/Dog), 16% Rare, 5% Legendary, 1% Ultra Legendary, with independent ~10% Foil roll and zero pity logic.
  - All 33+ open-source cartoon assets load cleanly (no missing images), Foil shimmer animates smoothly, card flip & Robot Voice work on every card, and Collection Page filters & silhouettes update immediately.

---

## 6. Future v2.0 Ideas
*(Add more asks here as you think of them!)*
