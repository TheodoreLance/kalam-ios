# Kalam — Egyptian Arabic Learning App (iOS 17+)

Personal iPhone app with interactive Home Screen & Lock Screen widgets, voice pronunciation recordings, and spaced repetition flashcards—pre-loaded with your 102 Egyptian Arabic words.

## What's Inside
- **Word Vault:** Searchable list of all 102 starter words (Franco-Arabic, pronunciation guide, Egyptian Arabic script, English meaning, category tags, and notes). Swipe right to mark Mastered, swipe left to delete, or tap `+` to add new words.
- **Voice Pronunciation Clips:** Tap any word (or record while adding a word) to record your girlfriend or yourself saying the word, saved locally in the shared App Group container.
- **Quick Practice (Flashcards):** 3D flip cards with topic filtering, AR ↔ EN direction toggle, inline audio playback, and simple spaced repetition (*Still Learning* vs. *Know It*) that surfaces tough words more often in both flashcards and widgets.
- **Interactive Widgets (iOS 17+):**
  - **Home Screen (Small & Medium):** Weighted-random unmastered word with interactive **Next**, **Mastered**, and **Show/Hide Meaning** buttons right on your Home Screen.
  - **Lock Screen (Rectangular & Inline):** Quick glance at a word + meaning.
- **Progress & Backup:** Mastery breakdown by category, widget refresh button, starter-word restore, and JSON export.

---

## Building & Installing via SideStore / AltStore

### Step 1: Install Xcode (One-time on Mac)
1. Install **Xcode** from the Mac App Store.
2. Open Xcode once to accept the license and install the iOS platform SDK.
3. Point the CLI to Xcode:
   ```bash
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   ```

### Step 2: Build the `.ipa` for SideStore / AltStore
Run the included build script from the `Kalam` directory:
```bash
chmod +x scripts/build_ipa.sh
./scripts/build_ipa.sh
```
This outputs an unsigned `build/Kalam.ipa` with both the main app and the Widget extension bundled together.

### Step 3: Sideload with SideStore (or AltStore)
1. **AirDrop** `build/Kalam.ipa` to your iPhone (or save it to iCloud Drive / Files).
2. Open **SideStore** (or **AltStore**) on your iPhone → tap **+** → select `Kalam.ipa`.
3. When prompted about **App Extensions / Widgets**, choose **Keep App Extensions** so the Home Screen & Lock Screen widgets are installed too.
   *(Note: A free Apple ID allows up to 3 active apps and 10 App IDs; Kalam + KalamWidgets counts as 1 app and 2 App IDs, leaving room for SideStore itself.)*
4. SideStore automatically re-signs and rewrites the App Group ID—`AppGroup.swift` checks `ALTAppGroups` automatically so your main app and widgets stay in sync.
5. Add the widget: Long-press your Home Screen (or Lock Screen) → **+** → search **Kalam**.

### Alternative: Run Directly from Xcode
1. Double-click `Kalam.xcodeproj` to open in Xcode.
2. Select both targets (**Kalam** and **KalamWidgets**) → **Signing & Capabilities** → choose your Apple ID under **Team**.
3. If needed, make the Bundle Identifiers unique (e.g., `com.yourname.kalam` and `com.yourname.kalam.widgets`) and update `APP_GROUP_ID` in Project Build Settings to match.
4. Select your iPhone and press **⌘R**.
