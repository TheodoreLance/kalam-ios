# Kalam v2.1 Plan & Roadmap

This document tracks all planned features, bug fixes, and UX polish for **Kalam v2.1**. Items listed here are **not yet implemented**—add or adjust anything before we start building.

---

## 1. Animal Cards Fixes & Polish
- **Fix Viewing Collected Cards:** Fix card tap/inspection in **My Cards** so tapping any collected animal card reliably opens the full interactive card viewer (flip, Robot Voice, Add to Flashcards, Equip Mascot).
- **True Blacked-Out Silhouettes for Unowned Cards:** Render uncollected animals using `.renderingMode(.template)` with solid `.black` fill so faces and details are completely hidden until pulled.
- **Equal Front & Back Card Dimensions:** Lock `cardFront` and `cardBack` in `AnimalTradingCardView` to the exact same fixed height/frame so the 3D flip is completely smooth with no size jump.

## 2. Smooth, Non-Sticky Flashcard Transitions
- **Fix Flip/Swipe Glitch:** In `FlashcardDeckView` and `FlashcardCardView`, reset `isFlipped = false` inside a non-animated transaction when advancing to the next card ID, and separate the card-swap transition from the 3D flip animation so the next card never appears mid-flip or "sticky."

## 3. Tab Bar Cleanup — Remove Dialogues, Add Dedicated "Cards & XP" Tab
- **Remove the Dialogues Tab:** Remove `DialoguesView` from `MainTabView`.
- **New 4-Tab Layout:**
  1. **Vault** — Word list, search, Study Again / Learning / Mastered filters.
  2. **Practice** — Flashcards and 5-Word Timed Quiz Sprints.
  3. **Cards** — Dedicated **Cards & XP** tab featuring your XP balance, Daily Hearts status, 1,000 XP Animal Mystery Packs, and My Animal Cards Collection.
  4. **Settings** — Clean settings-only tab (Themes, App Icons, Gemini AI, Notifications, App Lock, Spell-Check Vault, Backup).

## 4. Vault "Learning" Filter = Seen Words Only
- Update the **Learning** filter in `WordVaultView` to show only words you have actually encountered in quizzes or flashcards (`timesReviewed > 0 && !isMastered`).
- Unseen words remain visible under **All**.

## 5. Clear "Know It" to "Mastered" Progression & Mastery Decay
- **Defined Mastery Rule:** Answering **"Know It"** (or getting a word right in a Quiz Sprint) **3 times in a row** (`streak >= 3`) automatically promotes the word to **Mastered** (with a clear toast notification).
- **Visible Progress Indicator:** Display a compact 3-dot / `1/3` -> `2/3` -> `Mastered` progress indicator on flashcards, Vault rows, and Word Detail so you always know how close a word is to being mastered (while keeping the manual **Mark Mastered** button/swipe as an override).
- **Mastery Decay (Use It or Lose It):** If a **Mastered** word is not reviewed within a configurable window (default **14 days**, configurable in Settings: 7 / 14 / 30 days), it automatically moves back to **Learning** (with `streak = 1` so you only need 2 quick refresh reviews to re-master it, and a subtle "Needs Refresh" indicator). Checked automatically on app launch/foreground.

## 6. Daily Quiz Hearts & Card Loss Stakes
- **Daily Hearts Pool (3 Hearts max):** Displayed prominently on the new **Cards & XP** tab.
- **Missing Daily Quizzes Loses a Heart:** At day rollover, if you did not complete your daily quiz/review goal the previous day, you lose **1 Heart** (and evening Streak Saver reminders warn you before midnight).
- **0 Hearts = Lose a Collected Animal Card:** If your Hearts drop to **0**, you lose **1 random Animal Card** from your collection (decrementing its count or removing it if you only owned 1 copy), with a clear alert showing which card escaped, and your Hearts reset to **3**.
- **Recovering Hearts:** Completing your daily goal protects your Hearts and restores **+1 Heart** (up to 3) if you are below full.

## 7. Clean Grouped Settings with Sub-Pages
- Replace the long single-scroll Settings list with a clean, Apple Settings-style hub organized into focused sub-pages:
  - **Appearance & Icons:** Color Themes, Light/Dark Mode, Text Size, Custom App Icons.
  - **Study & Quizzes:** Flashcard display options, Haptics, Widget display options, 5-Word Quiz Mode, Quiz Timer, and Mastery Decay window (7 / 14 / 30 days).
  - **Streaks & Notifications:** Daily Streak Goal, Streak Saver Reminder, Scheduled Quiz Notifications, and Instant Quiz Bursts.
  - **App Lock & Focus:** Screen Time App Lock & Unlock Quiz configuration.
  - **AI & Dictionary:** Gemini AI Spell-Checker (Keychain API key), Spell-Check All My Words, and Franco-Arabic (2-3-7) Cheat Sheet.
  - **Data & Widgets:** Refresh Widgets, Restore Missing Starter Words, Export Vocabulary JSON.

## 8. Global No-Emoji Cleanup
- Replace any remaining emoji characters in Kalam UI strings, badges, notifications, and widget views with plain text or SF Symbols.

---

## Quality Control Checklist (Before Release)
- [ ] Clean Release archive (`Kalam` + `KalamWidgets`, 0 errors, SideStore-compatible).
- [ ] Zero-data-loss SwiftData lightweight migration verified.
- [ ] Verified card inspection, blacked-out silhouettes, and equal front/back flip size.
- [ ] Verified smooth flashcard swipe/advance with zero flip stickiness.
- [ ] Verified Hearts deduction and card-loss edge cases (including when collection is empty).
- [ ] Zero emoji characters in UI, notifications, docs, or release notes.
- [ ] Updated `README.md` / `DOCS.md` and published via `./scripts/publish.sh 2.1.0`.
