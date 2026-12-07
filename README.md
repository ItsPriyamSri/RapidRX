<div align="center">

<img src="assets/images/logo_mark.png" width="112" alt="RapidRX">

# RapidRX

**Every dose, on time · हर दवाई, समय पर**

*A prescription understanding agent that never guesses a dose.*

Hack-e-Awadh · UP AI Labs, Lucknow · HealthTech · **PS-01 Prescription Understanding Agent**
<br>Team **AfterBurners**

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Tests](https://img.shields.io/badge/tests-457%20passing-2E7D32)
![Offline first](https://img.shields.io/badge/offline-first-F4511E)
![Languages](https://img.shields.io/badge/हिंदी%20%2B%20English-111111)

**[⬇ Download the Android APK](https://github.com/ItsPriyamSri/RapidRX/releases/latest)**

</div>

---

## The problem

Even the best models read Indian handwritten prescriptions correctly only about half the time.
A system that bets on reading handwriting is right half the time about something that goes into
a person's body.

## The idea

RapidRX does not bet on handwriting. It collects **four sources that cross-question each other**:

| Source | What it is trusted for |
|---|---|
| 🗣️ **The doctor's own words** | *When* to take it — the doctor is the authority on timing |
| 📄 **The prescription photo** | Everything, when it can be read |
| 🧾 **The printed pharmacy bill** | *What* the medicine is — printed text reads at over 99% on the phone |
| 💊 **The chemist's note** | Catches a substitution at the counter |

A deterministic merge engine lines them up and marks every medicine 🟢 the sources agree,
🟡 needs a look, or 🔴 they disagree. **Where they disagree, both readings are shown and a person
decides.** Once approved, the plan becomes a daily schedule that reminds the patient, logs what
was taken, and tells the family on WhatsApp what was missed.

> **The rule behind every decision:** the app never silently picks between conflicting sources,
> and never invents a dose.

<div align="center">
<img src="test/goldens/wizard_7_medicine_cards_sources_en.png" width="300" alt="Medicine cards, each quoting its sources">
&nbsp;&nbsp;
<img src="test/goldens/wizard_3_takeaways_en.png" width="300" alt="Checking what the doctor said">
</div>

## How it works

```
 WELCOME     one page, once: English / हिंदी · who the phone is for ·
             name · age (patient) or mobile number (caretaker) · read aloud
             saved on the phone — every later launch opens straight to Today
             caretaker: family or paid → QR for the patient to scan
      │
      ▼
 TODAY       what is due now or up next · this week at a glance · today's doses
             the big + adds a prescription from any of the four sources
             Settings: language, read aloud, dose times, caretaker,
             demo tools, and "Start again" to bring the welcome page back
      │
      ▼
 NEW PRESCRIPTION — consent first, then a hub of four sources, any two unlock Next
   prescription (printed only; handwriting is skipped, honestly)
   what the doctor said · the bill · what the pharmacist said
      │
      ▼
   one card per medicine, 🟢🟡🔴, every source quoted, every name checked
   against the bundled medicine list — verified by the doctor, the
   pharmacist (a checklist per point) or me
   ─▶ your own times per slot ─▶ APPROVE ─▶ strip photos, front and back (optional)
      │
      ▼
 EVERY DAY   alarm at your time, again at +30 and +60
             one medicine per page: "Yes, taken" … "Taken all"
             "Not now" closes the app; reopening picks up where it stopped
             still not taken at +75? the caretaker gets an SMS
```

Everything runs **on the phone**, with no key and no network: ML Kit
reads the photos, a rule-based parser turns `1-0-1 p/c x 10 days` and *"subah ek, khane ke baad"*
into structure, and plain Dart does the cross-checking.

## Screens

On a real phone (vivo, Android 16), tangerine + amber theme:

| Welcome, once | Today | Add from any source | Consent first |
|---|---|---|---|
| <img src="docs/screenshots/v2/01-welcome.png" width="190"> | <img src="docs/screenshots/v2/02-home.png" width="190"> | <img src="docs/screenshots/v2/03-add-menu.png" width="190"> | <img src="docs/screenshots/v2/04-consent.png" width="190"> |

| Four sources, any two | The dose alarm | Schedule + month | Settings |
|---|---|---|---|
| <img src="docs/screenshots/v2/05-sources-hub.png" width="190"> | <img src="docs/screenshots/v2/06-alarm.png" width="190"> | <img src="docs/screenshots/v2/07-schedule.png" width="190"> | <img src="docs/screenshots/v2/08-settings.png" width="190"> |

Rendered by the test suite:

| Photos, labelled | On the phone | Where they fit | Caregiver |
|---|---|---|---|
| <img src="test/goldens/wizard_8_photos_en.png" width="190"> | <img src="test/goldens/wizard_11_processing_en.png" width="190"> | <img src="test/goldens/wizard_6_placement_en.png" width="190"> | <img src="test/goldens/caregiver_home_full_en.png" width="190"> |

Every image in the last row is a **golden test**: the real app rendered at phone size with the real fonts, driven
by the real controller. If the parser or the merge engine changes what a row says, these pictures
change with it.

## Built for the person who actually takes the tablets

- **Set up once.** One welcome page, saved on the phone; reopening the app goes straight to
  Today. Settings → *Start again* brings the welcome page back, and medicines stay
- **Hindi and English**, chosen once — medicine names stay in English letters everywhere, because
  the patient matches them against the strip in their hand
- **Body text never below 20pt, tap targets never below 64px**, one decision per screen
- **Voice help** reads every screen aloud in the chosen language, and keeps working offline
- **Pictograms with words**, never instead of them
- **Two gates before a dose is logged** — a tick per medicine, then "सब ले ली"

## Guardrails

- **Consent is a gate.** Nothing is captured before a plain-words yes.
- **A content gate on every input** turns away a holiday photo or a café receipt — with the reason
  shown, and always a "use it anyway".
- **Nothing leaves the phone** but the caretaker's missed-dose SMS. Handwritten prescriptions
  are not read at all: a wrong reading would clash with everything else.
- **A red card cannot be confirmed** until a person picks which source is right.
- **A timing the doctor gave is never moved.** A timing nobody gave is labelled a suggestion.
- **Nothing claims more than it did** — "sent" and "opened in WhatsApp" are different words.

## Install

Download `app-release.apk` from the [latest release](https://github.com/ItsPriyamSri/RapidRX/releases/latest)
and open it on an Android phone (allow installing from this source when asked). The demo tools
— ring the dose alarm now, or in 15 seconds on a locked phone — are under **Settings → Demo
tools**.

## Run it

Requires Flutter 3.47 (Dart 3.13).

```bash
flutter pub get
flutter test
```

```powershell
.\tools\run.ps1 -Device windows     # the phone layout, on a laptop
.\tools\web.ps1                     # release web build on localhost:8080
.\tools\run.ps1 -Build apk          # the Android APK
```

Keys are optional and never committed — see [`docs/RUNBOOK.md`](docs/RUNBOOK.md).

## Project layout

```
lib/
  domain/     the deterministic core — pure Dart, no Flutter
              sig_parser · mention_extractor · name_matcher · merge_engine
              content_gate · schedule_engine · placement_advisor · reminder_planner
  features/   onboarding · wizard · doses · caregiver · visit · patient · medicines
  platform/   native capabilities, each split so the stub says why it cannot, never fakes it
              text_recogniser · dictation · dose_reminders · caretaker_sms
  core/       theme (all colours in theme/app_colors.dart) · strings (en + hi) · voice (Kokoro) · shared widgets
test/         457 tests, including golden screenshots of every screen in both languages
docs/         decisions · gotchas · runbook · voice-agent design · HANDOFF (done vs left)
```

## Honest about what it is

This is a hackathon build. Medical data stays on the phone (no cloud database yet), and the phone-call voice agent is
[designed](docs/VOICE_AGENT.md) but not built. **What is built vs still open** is in
[`docs/HANDOFF.md`](docs/HANDOFF.md). The runbook lists
[gaps to say out loud](docs/RUNBOOK.md#known-gaps--say-them-before-anyone-finds-them), and why
each choice was made is in [`docs/DECISIONS.md`](docs/DECISIONS.md).

**RapidRX is not medical advice.** Every row that reaches a schedule was checked by a person.

---

<div align="center">
<sub>Built by Team AfterBurners for Hack-e-Awadh 2026 · Fonts: Noto Sans and Poppins (SIL Open Font License)</sub>
</div>
