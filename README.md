<div align="center">

<img src="assets/images/logo_mark.png" width="112" alt="RapidRX">

# RapidRX

**Every dose, on time · हर दवाई, समय पर**

A medicine reminder app for Indian families that reads a prescription carefully,<br>
checks it against more than one source, and never guesses a dose.

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Tests](https://img.shields.io/badge/tests-437%20passing-2E7D32)
![Works offline](https://img.shields.io/badge/works-offline-F4511E)
![Languages](https://img.shields.io/badge/हिंदी%20%2B%20English-111111)

### [⬇ Download the Android app](https://github.com/ItsPriyamSri/RapidRX/releases/latest)

Built by Team **AfterBurners** for Hack-e-Awadh 2026 (UP AI Labs, Lucknow) · HealthTech track, PS-01

</div>

---

## Why we built it

After a doctor's visit, most people leave with a handwritten slip, a pharmacy bill and a few
spoken instructions they half remember. Older patients in particular end up unsure which tablet
is for what, and when to take it.

Most "AI prescription readers" try to solve this by reading the handwriting. The problem is that
even the best models get Indian handwritten prescriptions right only about half the time, and a
wrong reading here means a wrong dose.

RapidRX takes a different route. Instead of trusting one blurry photo, it gathers what you
already have and lets those pieces check each other.

## How it works

You add a new prescription from **any two of four sources**:

| Source | What we trust it for |
|---|---|
| 🗣️ **What the doctor said** (recorded or typed) | *When* to take each medicine |
| 📄 **The prescription** (printed ones) | The full picture, when it is readable |
| 🧾 **The pharmacy bill** | *Which* medicine you actually bought. Printed text reads reliably |
| 💊 **What the pharmacist said** | Catches a brand swap at the counter |

RapidRX lines these up and shows one card per medicine:

- 🟢 **The sources agree.** Good to go.
- 🟡 **Worth a quick look.** Something was missing or unclear.
- 🔴 **The sources disagree.** Both readings are shown side by side, and a person picks the right one.

Nothing reaches the schedule until someone approves it. **The app never quietly picks between
two conflicting answers, and never makes up a dose.**

Once approved, the medicines turn into a daily schedule with alarms. If a dose is missed, the
family hears about it.

## Screenshots

Taken on a real phone (vivo, Android 16):

| Set up once | Today at a glance | Add a prescription | Asks before it records |
|---|---|---|---|
| <img src="docs/screenshots/v2/01-welcome.png" width="190"> | <img src="docs/screenshots/v2/02-home.png" width="190"> | <img src="docs/screenshots/v2/03-add-menu.png" width="190"> | <img src="docs/screenshots/v2/04-consent.png" width="190"> |

| Any two of four sources | The dose alarm | Schedule and month view | Settings |
|---|---|---|---|
| <img src="docs/screenshots/v2/05-sources-hub.png" width="190"> | <img src="docs/screenshots/v2/06-alarm.png" width="190"> | <img src="docs/screenshots/v2/07-schedule.png" width="190"> | <img src="docs/screenshots/v2/08-settings.png" width="190"> |

A few more, rendered straight from the test suite:

| Every card shows its sources | Checking with the pharmacist | Where each dose fits | The caretaker's view |
|---|---|---|---|
| <img src="test/goldens/flow_6_verify_sources_en.png" width="190"> | <img src="test/goldens/flow_7_verify_pharmacist_en.png" width="190"> | <img src="test/goldens/flow_8_placement_en.png" width="190"> | <img src="test/goldens/caregiver_home_full_en.png" width="190"> |

## What you get

**For the patient**

- **One setup page, shown once.** Pick English or हिंदी, enter a name and age, and you are done.
  Every later launch opens straight to today's medicines.
- **A clear "Today" screen.** What is due now, what comes next, and how the week has gone.
- **Alarms that actually ring.** At your chosen time, then again after 30 and 60 minutes. Tick
  each medicine as you take it, or tap *Taken all*. *Not now* closes the alarm, and reopening
  the app picks up where you left off.
- **Made for older eyes and hands.** Large text, big buttons, one decision per screen, and icons
  that always come with words.
- **Read aloud.** Every screen can be spoken in Hindi or English.
- **Medicine names stay in English letters**, even in Hindi mode, so they match the strip in your hand.
- **Optional strip photos** (front and back), so you can tell similar-looking tablets apart.

**For the family**

- **Pair with a QR code.** The caretaker shows a code, the patient scans it, and the two phones are linked.
- **Missed-dose alerts.** If a dose still is not marked taken about 75 minutes after it was due,
  the caretaker gets an SMS.
- **A caretaker home screen** showing how the patient is doing.

**Privacy and safety**

- **Asks first.** Nothing is recorded or photographed until you say yes.
- **Your medical data stays on your phone.** Photo reading, cross-checking and scheduling all
  happen on the device. There is no account and no cloud database.
- **Turns away the wrong photo.** A holiday picture or a café receipt gets a polite "this doesn't
  look like a prescription", with the option to use it anyway.
- **A red card can't be approved** until someone decides which source is right.
- **It doesn't overstate itself.** If a timing came from the doctor it is kept as is; if nobody
  gave one, the app labels its own as a suggestion.

## Install

1. Download the APK from the [latest release](https://github.com/ItsPriyamSri/RapidRX/releases/latest).
2. Open it on your Android phone and allow installing from this source when asked.

Want to see an alarm without waiting for one? Go to **Settings → Demo tools** to ring it now or
in 15 seconds. *Start again* in the same place brings back the setup page (your medicines stay).

## Under the hood

For anyone curious about the technical side:

- **Flutter 3.47** (Dart 3.13), Material 3 with a tangerine and amber theme. Every colour lives
  in one file, `lib/core/theme/app_colors.dart`.
- **Google ML Kit** reads printed text from photos, on the phone.
- **A rule-based parser** turns things like `1-0-1 p/c x 10 days` or *"subah ek, khane ke baad"*
  into a structured schedule. No language model sits in the dosing path.
- **A merge engine in plain Dart** compares the sources and checks every name against a bundled
  list of Indian medicines.
- **Read-aloud voice** uses a natural-sounding online voice (Kokoro) the first time a sentence is
  needed, caches it for offline use, and falls back to the phone's own voice.
- **437 automated tests**, including "golden" screenshot tests that render real screens in both
  languages, so a change in wording or layout shows up immediately.

### Run it yourself

```bash
flutter pub get
flutter test
flutter run
```

The project pins Flutter through [fvm](https://fvm.app) (`.fvmrc`). On Windows, `tools/run.ps1`
and `tools/web.ps1` wrap the common runs and builds.

### Project layout

```
lib/
  domain/     the core logic in pure Dart: parsing, name matching, merging, scheduling
  features/   onboarding, the add-prescription wizard, doses, caretaker, pairing, sync
  platform/   phone features (text recognition, alarms, SMS, QR), each with a safe stub
  core/       theme, English and Hindi strings, voice, shared widgets
test/         unit, widget and golden screenshot tests
```

## Where it stands

RapidRX started as a hackathon project and works end to end on Android today. A few things are
still on the list: handwritten prescriptions are deliberately skipped for now, there is no cloud
backup yet, and the phone-call voice agent is [designed](docs/VOICE_AGENT.md) but not built.

**RapidRX is not medical advice.** Always follow your doctor. The app's job is to help you
remember what they said, and every medicine on the schedule was confirmed by a person.

---

<div align="center">
<sub>Made with care by Team AfterBurners · Fonts: Noto Sans and Poppins (SIL Open Font License)</sub>
</div>
