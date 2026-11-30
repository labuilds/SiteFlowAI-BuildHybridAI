# SiteFlow AI: Site Audit

> **Voice-first, offline-capable site inspection & punch-list copilot for iOS.**  
> Built for the [#BuildHybridAI 2026](https://firebasehybridaihackathon.devpost.com/) Hackathon.

[![Platform](https://img.shields.io/badge/Platform-iOS%2018%2B-blue.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)
[![Firebase](https://img.shields.io/badge/Firebase-AI%20Logic%20SDK-yellow.svg)](https://firebase.google.com)
[![License](https://img.shields.io/badge/License-Apache%202.0-green.svg)](LICENSE)

---

## Why SiteFlow AI

Site inspections on active construction projects are still surprisingly manual. The [FMI & PlanGrid *Construction Disconnected* study](https://www.plangrid.com/press-releases/fmi-report/) found that construction teams lose **5.5 hours every week** tracking down project data, and **22% of rework** comes from bad or hard-to-share project information.

Existing mobile inspection apps prove superintendents already pay for field tools, but most still work like digital paper forms: you have to stop, pull off your gloves, tap through dropdowns, and type every issue by hand. Cloud-only AI apps break down too, because basements, concrete elevator cores, and mechanical rooms kill cell signal.

**SiteFlow AI** solves both:
- Speak a 4-second voice note offline and log a structured issue **on-device at $0.00 API cost**.
- Or record an entire walkthrough while snapping photos and let **Cloud Gemini** split the recording into separate issues, match photos by timestamp, and generate a formatted PDF ready to send to subcontractors.

---

## What It Does

- **Voice & Photo Issue Capture:** Tap the dictate button in the bottom-right thumb zone, speak naturally (transcribed on-device via `SFSpeechRecognizer`), and extract a structured issue—title, trade, severity, location, assignee, and repair action—at **$0.00** API cost.
- **Walk & Record:** Record a continuous audio walkthrough while snapping photos along the way. If you're offline in a dead zone, the recording and photos queue locally; once back online, Cloud Gemini splits the audio into individual issues, matches each photo to the right issue by timestamp, and titles the clip.
- **Annotate, Sign & Export:** Mark up issue photos, capture an auditor signature, preview the full report, and export a formatted **PDF** or **CSV** to share directly with subcontractors.

---

## Hybrid AI Architecture

`HybridAIManager` routes each workflow to the right tier instead of forcing everything through one model:

```
┌───────────────────────────────────────────────────────────────────────────┐
│                          SITEFLOW HYBRID ENGINE                           │
├─────────────────────────────────────┬─────────────────────────────────────┤
│  1. ON-DEVICE PRIMARY + FALLBACK    │  2. MULTIMODAL CLOUD PROCESSING     │
├─────────────────────────────────────┼─────────────────────────────────────┤
│ • Apple FoundationModels first      │ • FirebaseAILogic (Google AI)       │
│   (SystemLanguageModel.default /    │ • Models: gemini-3.5-flash-lite     │
│    LanguageModelSession)            │   (+ gemini-3.8-flash &             │
│ • Text on iOS 26; text + up to 4    │    gemini-flash-latest fallbacks)   │
│   images on iOS 27+                 │ • Strict JSON Schema output         │
│ • Falls back to Cloud Gemini via    │ • Splits continuous Walk & Record   │
│   FirebaseAILogic if unsupported    │   audio into issues & aligns photos │
│ • Queues offline via NWPathMonitor  │   by capture timestamp              │
└─────────────────────────────────────┴─────────────────────────────────────┘
```

### Tech Stack
- **iOS App:** Native SwiftUI (`iOS 18.0+` deployment target, with iOS 26 Liquid Glass styling and iOS 26/27 `FoundationModels` support).
- **Local Media Persistence (`LocalMediaStore`):** Site photos, project covers, and signatures are stored as `SHA256`-hashed JPEG files in `Documents/Photos/`, keeping session metadata lightweight and offline-safe.
- **Firebase Stack:** `FirebaseCore`, `FirebaseAppCheck` (`AppCheckDebugProvider` in debug, `AppAttestProvider` in release), `FirebaseAILogic`, and `FirebaseCrashlytics`.

---

## Getting Started

### Prerequisites
- macOS 15+ with **Xcode 16.3+** (SwiftPM will automatically resolve `firebase-ios-sdk` `13.2.0` on first open)
- iOS 18.0+ Simulator or physical iPhone *(Cloud Gemini via `FirebaseAILogic` works on Simulator and device; on-device `FoundationModels` requires a physical Apple Intelligence device running iOS 26+)*
- A [Firebase](https://console.firebase.google.com/) project with:
  - **Firebase AI Logic** enabled using the **Gemini Developer API** backend
  - *(Optional)* **Firebase App Check** registered for your iOS bundle ID
- *(Optional)* `xcodegen` (`brew install xcodegen`) if regenerating `SiteFlowAI.xcodeproj` from `project.yml`

### Build & Run
1. **Clone the repository:**
   ```bash
   git clone https://github.com/labuilds/SiteFlowAI-BuildHybridAI.git
   cd SiteFlowAI-BuildHybridAI
   ```
2. **Register your own Bundle ID & add Firebase configuration** *(required before building, as the Crashlytics dSYM build phase expects this file)*:
   - Because `com.siteflowai.app` is registered to our Apple Developer team, you'll need to use your own unique Bundle ID (e.g., `com.yourname.siteflowai`).
   - In your Firebase project, register an iOS app with that same Bundle ID, download `GoogleService-Info.plist`, and place it at:
     ```
     SiteFlowAI/Resources/GoogleService-Info.plist
     ```
   - Alternatively, copy `SiteFlowAI/Resources/GoogleService-Info.plist.example` to `SiteFlowAI/Resources/GoogleService-Info.plist` and fill in your Firebase project keys (including your `BUNDLE_ID`).
   - *(CI / Xcode Cloud note: `ci_scripts/ci_post_clone.sh` decodes `GOOGLE_SERVICE_INFO_PLIST_BASE64` from an encrypted environment variable into `SiteFlowAI/Resources/GoogleService-Info.plist`.)*
3. **Open the project in Xcode:**
   ```bash
   open SiteFlowAI.xcodeproj
   ```
4. **Update Signing & Bundle Identifier:**
   - Select the **SiteFlowAI** target → **Signing & Capabilities**.
   - Change **Team** to your own Apple Developer team and change **Bundle Identifier** from `com.siteflowai.app` to your own unique Bundle ID (matching the `BUNDLE_ID` in your `GoogleService-Info.plist`).
5. **Run (`Cmd + R`):**
   - Select your target iPhone or Simulator and press **Cmd + R**.
   - **App Check in Debug:** Debug builds use `AppCheckDebugProvider`. If App Check is enforced on `Firebase AI Logic` in your Firebase project, copy the debug token printed in the Xcode console and add it under **Firebase Console → App Check → Apps → Manage debug tokens**.

---

## License

Licensed under the [Apache License 2.0](LICENSE).
