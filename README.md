<p align="center">
  <img src="assets/icon.png" width="110" height="110" alt="Kalam App Icon" style="border-radius: 24px;" />
</p>

<h1 align="center">Kalam (كلام) — Egyptian Arabic Learning App</h1>

<p align="center">
  <strong>Native SwiftUI iOS 17+ app for learning spoken Egyptian Arabic (<em>Masri</em>)</strong><br/>
  FSRS Spaced Repetition • Gemini Live Egyptian Voice • Interactive Widgets • Collectible Animal Packs • App Lock Quiz
</p>

<p align="center">
  <a href="DOCS.md"><strong>Full Documentation (DOCS.md)</strong></a> •
  <a href="https://github.com/TheodoreLance/kalam-ios/releases/latest"><strong>Latest Release (.ipa)</strong></a> •
  <a href="#the-learning-algorithm"><strong>Learning Science</strong></a> •
  <a href="#the-science-behind-mystery-packs--gamification"><strong>Gamification Science</strong></a>
</p>

---

## At a Glance

- **What it is:** A fast, offline-first iPhone app built for learning real spoken Cairene Egyptian Arabic (*Masri*)—not textbook Modern Standard Arabic.
- **How you learn:** Research-backed **FSRS spaced repetition**, timed **5-Word Quiz Sprints**, **Speaking Tests (Beta)** with `ar-EG` speech recognition, and flashcard-style **Home Screen widgets**.
- **Authentic Egyptian Voice:** Streams native Cairene Egyptian Arabic pronunciation via **Gemini Live API** (Unlimited RPM) with automatic local `.wav` caching for instant offline replay, plus custom voice recordings.
- **Daily Habit Loop:** Complete **20 words + 8 quizzes/day** to extend your streak, protect your **3 Daily Hearts**, and earn **1,000 XP** to open collectible Egyptian Animal Mystery Packs.
- **1-Tap SideStore / AltStore Install:** Add `https://raw.githubusercontent.com/TheodoreLance/kalam-ios/main/source.json` in SideStore or AltStore Sources.

---

## Screenshots (Dark Mode — Twilight Rose Theme)

<p align="center">
  <img src="assets/screenshots/vault.jpg" width="19%" alt="Kalam Word Vault in Dark Mode" />
  <img src="assets/screenshots/practice.jpg" width="19%" alt="Flashcards and 5-Word Quiz in Dark Mode" />
  <img src="assets/screenshots/cards.jpg" width="19%" alt="Cards and XP Collection in Dark Mode" />
  <img src="assets/screenshots/card-front.jpg" width="19%" alt="Animal Trading Card Front in Dark Mode" />
  <img src="assets/screenshots/card-back.jpg" width="19%" alt="Animal Trading Card Back in Dark Mode" />
</p>

---

## The Learning Algorithm

Kalam's core study engine is built on **FSRS (Free Spaced Repetition Scheduler)** combined with four empirically validated principles from cognitive psychology and Second Language Acquisition (SLA).

### 1. FSRS Forgetting Curve (`Stability`, `Difficulty`, `Retrievability`)
Every word in Kalam tracks three adaptive memory parameters:
- **Stability (`S`):** The number of days until your probability of recalling the word drops to **90%**.
- **Difficulty (`D`, 1.0–10.0):** How intrinsically hard the word is for you, updated dynamically after every recall or lapse.
- **Retrievability (`R(t)`):** Your live estimated probability of remembering the word right now, modeled by the FSRS power-law forgetting curve:

```text
R(t) = (1 + t / (9 * S))^-1
```

where `t` is the elapsed time in days since your last review.

- **Optimal Review Timing:** Words are weighted so that lapsed (**Study Again**) words and **Due** words with the lowest live `R(t)` surface right before you would forget them.
- **Mastery & Automatic Decay:** Recalling a word 3 consecutive times promotes it to **Mastered** with growing Stability (`1d -> ~3d -> ~10d+`). Whenever a Mastered word's live `R(t)` drops below **85%** (or exceeds your configured max decay window), Kalam automatically moves it back to **Learning** for a quick refresh.

### 2. Cognitive Science Principles Built Into Every Session
- **Active Recall & The Testing Effect:** Flashcards hide the English meaning until flipped, widgets default to hidden English, and 5-Word Quizzes require active retrieval (listening, matching, typing Franco-Arabic, and speaking) rather than passive re-reading.
- **Desirable Difficulty & Interleaving:** Sessions interleave due reviews, lapsed words, and unseen vocabulary across topics and recall directions (`AR -> EN`, `EN -> AR`, audio-only, and production) so memory traces generalize instead of relying on short-term pattern recognition.
- **Dual Coding:** Each card pairs Arabic script, Egyptian Franco-Arabic (`2-3-7`), CAPS-stressed English phonetics, paired Girl/Guy forms, and native Cairene audio so phonological and visual pathways reinforce each other.
- **Output Hypothesis:** Speaking Tests (Beta, using `ar-EG` speech recognition) and Franco-Arabic typing force active language production, closing the gap between recognizing a word and actually saying it in conversation.

### Academic Sources
- **Roediger, H. L., & Karpicke, J. D. (2006).** *Test-Enhanced Learning: Taking Memory Tests Improves Long-Term Retention.* Psychological Science, 17(3), 249–255.
- **Bjork, E. L., & Bjork, R. A. (2011).** *Making Things Hard on Yourself, But in a Good Way: Creating Desirable Difficulties to Enhance Learning.* In *Psychology and the Real World*, Worth Publishers, 56–64.
- **Paivio, A. (1986).** *Mental Representations: A Dual Coding Approach.* Oxford University Press.
- **Swain, M. (1985).** *Communicative Competence: Some Roles of Comprehensible Input and Comprehensible Output in Its Development.* In *Input in Second Language Acquisition*, Newbury House.
- **Ye, J., Su, J., & Cao, Y. (2022).** *A Stochastic Shortest Path Algorithm for Optimizing Spaced Repetition Scheduling (FSRS).* Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and Data Mining.

---

## The Science Behind Mystery Packs & Gamification

Spaced repetition only works if you actually come back every day. Kalam pairs FSRS with a self-contained, zero-microtransaction reward loop designed around behavioral psychology to drive consistent daily return:

### 1. Variable-Ratio Reinforcement (1,000 XP Mystery Packs)
Every flashcard review, quiz sprint, and daily streak bonus awards XP. At **1,000 XP**, you can open a **1-Card Egyptian Animal Mystery Pack** containing 1 of 33 Egyptian Arabic animal cards with pure, transparent odds (no pity timer, no paid currency):
- **Common (78%):** 10 everyday animals (`2otta` Cat & `Kalb` Dog weighted 3x)
- **Rare (16%):** 9 Nile & desert animals (`Gamal`, `7osan`, `Ta3lab`, `Ghazal`, etc.)
- **Legendary (5%):** 9 iconic animals (`Asad`, `Temsa7`, `Sa2r`, `Nisr`, `2ersh`, etc.)
- **Ultra Legendary (1%):** 5 mythic Egyptian icons (`Abu el Houl`, `Go3ran Zahabi`, `Ibn Awa`, `3an2a2`, `2otta Far3oneya`)
- **Foil Variety (10% independent roll):** Any card can drop as a holographic Foil.

In behavioral psychology, **variable-ratio reinforcement** (Ferster & Skinner, 1957) produces significantly higher, steadier response rates than fixed, predictable point counters. Combined with **dopamine reward prediction error** (Schultz, Dayan & Montague, 1997)—where an unexpected Rare, Legendary, or Foil pull triggers a stronger motivational signal than an expected reward—opening a pack turns 1,000 XP of vocabulary study into an anticipated milestone.

### 2. Loss Aversion & Commitment Stakes (3 Daily Hearts)
You hold **3 Daily Hearts** (displayed in the top right of the app and on the Streak Widget). Completing your daily goal (**20 words + 8 quizzes**) protects your Hearts and restores +1 Heart up to 3. Missing a day deducts 1 Heart; reaching **0 Hearts** releases 1 random collected Animal Card and resets your Hearts to 3.

Under **Prospect Theory** (Kahneman & Tversky, 1979), people experience the psychological impact of losing something they already own roughly twice as strongly as the pleasure of gaining an equivalent reward. Putting collected cards gently at stake creates a strong daily commitment mechanism without punishing beginners.

### 3. Collection Completion & Open Loops (Blacked-Out Silhouettes)
Uncollected cards appear in **My Cards** as solid-black silhouettes with hidden faces. This leverages the **Zeigarnik Effect** (Zeigarnik, 1927)—incomplete sets stay mentally salient and motivate returning to reveal the next silhouette—while every pulled card doubles as a real Egyptian Arabic vocabulary item you can flip, listen to, add to your Vault, or equip as your **Streak Widget Mascot**.

### Behavioral Science Sources
- **Ferster, C. B., & Skinner, B. F. (1957).** *Schedules of Reinforcement.* Appleton-Century-Crofts.
- **Schultz, W., Dayan, P., & Montague, P. R. (1997).** *A Neural Substrate of Prediction and Reward.* Science, 275(5306), 1593–1599.
- **Kahneman, D., & Tversky, A. (1979).** *Prospect Theory: An Analysis of Decision under Risk.* Econometrica, 47(2), 263–291.
- **Zeigarnik, B. (1927).** *Das Behalten erledigter und unerledigter Handlungen (On Finished and Unfinished Tasks).* Psychologische Forschung, 9, 1–85.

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
./scripts/publish.sh 2.2.1 "Release notes here"
```

See **[DOCS.md](DOCS.md)** for full setup guides (Gemini Live API key, Screen Time Shortcuts Automation, Speaking Tests Beta, and architecture notes).

---

## Credits & Attribution
- **Open-Source Cartoon Animal Artwork:** [OpenMoji](https://openmoji.org/) (CC BY-SA 4.0).
