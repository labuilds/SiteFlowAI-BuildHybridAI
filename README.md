# SiteFlow AI ⚡
> **Title:** `SiteFlow AI: Site Audit`  
> **Subtitle:** `Punch List & Snagging Reports`  
> **The Voice-First, Offline Site Audit & Punch List Copilot**  
> *Built for the [#BuildHybridAI 2026](https://firebasehybridaihackathon.devpost.com/) Hackathon.*

[![Platform](https://img.shields.io/badge/Platform-iOS%2018%2B-blue.svg)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)
[![Firebase](https://img.shields.io/badge/Firebase-AI%20Logic%20Hybrid%20SDK-yellow.svg)](https://firebase.google.com)

---

## 🏗️ The Problem: The "Double-Handling" Trap

In commercial construction and property management, superintendents walk dusty, subterranean basements, concrete elevator shafts, and structural vaults—**literal Faraday cages with zero cellular signal**.

* **Today's miserable reality:** Inspectors take 60+ photos on their phone, scribble rough notes on paper with work gloves on, and spend **2 hours every evening back at the job trailer** manually matching photos to room numbers, assigning trades, and typing Word/Excel punch-lists.
* **Why cloud-only AI fails:** Apps like ChatGPT or Claude fail instantly in dead zones with *"No Internet Connection"* errors.
* **Why on-device AI alone fails:** Small local models cannot fit 50 high-res photos and 200 pages of municipal building codes into their small context window to cross-correlate systemic flaws.

---

## ⚡ The Solution: True Hybrid AI Architecture

SiteFlow leverages the **Firebase AI Logic Hybrid Inference SDK** to combine local on-device speed with cloud frontier intelligence:

```
┌────────────────────────────────────────────────────────────────────────┐
│                         SITEFLOW HYBRID ENGINE                         │
├─────────────────────────────────────┬──────────────────────────────────┤
│    ⚡ ON-DEVICE (Apple Foundation)   │    ☁️ CLOUD (Gemini 2.0 Flash)    │
├─────────────────────────────────────┼──────────────────────────────────┤
│ • $0.00 marginal cost per capture   │ • Multi-document reasoning       │
│ • Sub-30ms latency (instant UI)     │ • Cross-trade root cause analysis│
│ • 100% offline in dead-zone basements│ • OSHA / building code synthesis │
│ • Routine task: voice-to-defect     │ • Master executive audit report  │
│   classification, trade & severity  │   generation and PDF export      │
└─────────────────────────────────────┴──────────────────────────────────┘
```

---

## 📱 Features

1. **Hands-Free Voice Defect Capture:**
   - Designed for heavy work gloves: tap once (or hold), speak for 4 seconds, and walk away.
   - On-device speech recognition via `SFSpeechRecognizer` (`requiresOnDeviceRecognition = true`).
2. **Instant Structured Defect Tagging (0ms, $0.00):**
   - Automatically extracts `Title`, `Trade` (Plumbing, Electrical, Structural, HVAC, Drywall, Safety), `Severity` (Low, Medium, High, Critical), `Location`, and `Recommended Action`.
3. **Inference Telemetry HUD:**
   - Real-time HUD showing:
     - Number of local inferences executed
     - Estimated cloud token dollars saved ($0.035 saved per note)
     - Average local latency (18–25ms) vs. cloud latency
     - Live **"Dead-Zone Mode"** toggle switch for testing and demos
4. **Cloud Gemini Master Synthesis:**
   - Ingests all 20–50 defects to detect cross-trade dependencies (e.g., *“Notice: Plumbing condensation in mechanical chase is directly causing downstream drywall deterioration”*).
   - Generates an executive summary and subcontractor action items.
5. **1-Click Certified PDF Export:**
   - Generates an inspection report PDF complete with project header, severity breakdown, and the SiteFlow referral footer.

---

## 🚀 Getting Started

### Prerequisites
- macOS 15+ with **Xcode 16.3+**
- iOS 18.0+ Simulator or Device (iOS 26+ Apple Intelligence device for on-device `FoundationModels`)
- A Firebase project with **Firebase AI Logic** enabled (and **App Check** configured)
- *(Optional)* `xcodegen` (`brew install xcodegen`) if regenerating the `.xcodeproj`

### Build & Run
1. Clone the repository:
   ```bash
   git clone https://github.com/labuilds/SiteFlowAI-BuildHybridAI.git
   cd SiteFlowAI-BuildHybridAI
   ```
2. Add your Firebase config:
   - Download `GoogleService-Info.plist` from your Firebase Console (or copy `SiteFlowAI/Resources/GoogleService-Info.plist.example` to `SiteFlowAI/Resources/GoogleService-Info.plist` and fill in your Firebase project keys).
3. Open `SiteFlowAI.xcodeproj` in Xcode:
   ```bash
   open SiteFlowAI.xcodeproj
   ```
4. Select your target iPhone/Simulator and press **Cmd + R** to run. *(Debug builds automatically use `AppCheckDebugProvider`; check Xcode console for your debug token if App Check is enforced in your Firebase project.)*

---

## 👥 Hackathon Track Alignment
- **Grand Prize ($10,000):** Comprehensive hybrid inference architecture demonstrating both on-device necessity and cloud escalation.
- **Best iOS App ($3,000):** Purpose-built SwiftUI application designed for mobile field capture with on-device intelligence and native hardware integration.
