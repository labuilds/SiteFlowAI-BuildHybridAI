# Reusable Setup & Packaging Guide: Firebase Hybrid AI (`13.2.0+` + Apple Foundation Models) on iOS

This guide documents:
1. **How the new Firebase `13.2.0+` Hybrid AI architecture is wired up** (On-Device Apple Foundation Models + `GeminiLanguageModel` cloud fallback).
2. **The exact packaging, SPM resolution, and Xcode Cloud build-push pipeline** required to compile and ship it to TestFlight — especially when your local Mac runs an older Xcode than iOS 27.

> **Legacy `12.19.3` Fallback:** If you ever need the older `HybridModel` wrapper pattern, see [`FIREBASE_HYBRID_AI_LEGACY_12_19_3_FALLBACK.md`](./FIREBASE_HYBRID_AI_LEGACY_12_19_3_FALLBACK.md).

---

## 1. Prerequisites & Compatibility Matrix

| Component | Minimum Requirement | Notes |
|---|---|---|
| **Target Device** | iPhone 15 Pro / 16 / 16 Pro / 17+ (8 GB+ RAM) | Apple Intelligence & Apple Neural Engine required |
| **Device OS** | iOS 26.0+ (on-device) / iOS 27.0+ (`geminiLanguageModel`) | Apple Intelligence & Siri enabled in Settings; ~3 GB on-device weights downloaded |
| **Xcode / Runner SDK** | Xcode 27.2+ (iOS 27 SDK) | Required to compile `FoundationModels` & `FirebaseAILogic` `13.2.0` |
| **Firebase iOS SDK** | `13.2.0+` | Uses `ai.geminiLanguageModel(name:)` directly inside Apple's `LanguageModelSession` |
| **App Deployment Target** | `iOS 18.0` (or `26.0`) | If `18.0`, wrap `SystemLanguageModel`/`LanguageModelSession()` in `if #available(iOS 26.0, *)` and `geminiLanguageModel(name:)` in `if #available(iOS 27.0, *)` |

---

## 2. How the New `13.2.0` Hybrid AI Is Hooked Up

### Step A: App Startup ([`SiteFlowAIApp.swift`](../SiteFlowAI/App/SiteFlowAIApp.swift))
1. Bundle `GoogleService-Info.plist` inside the app target.
2. Initialize Firebase at launch in `App.init()`:
   ```swift
   #if canImport(FirebaseCore)
   if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
       FirebaseApp.configure()
   }
   #endif
   ```

### Step B: Module Imports ([`HybridAIManager.swift`](../SiteFlowAI/Services/HybridAIManager.swift))
Import `FirebaseAILogic` first (since `13.x` consolidated the SDK under `FirebaseAILogic`, with `#elseif canImport(FirebaseAI)` for compatibility) and `FoundationModels`:
```swift
#if canImport(FirebaseAILogic)
import FirebaseAILogic
import FirebaseAppCheck
import FirebaseCore
#elseif canImport(FirebaseAI)
import FirebaseAI
import FirebaseAppCheck
import FirebaseCore
#endif
#if canImport(FoundationModels)
import FoundationModels
#endif
```

### Step C: Availability Check
Check Apple's native `SystemLanguageModel.default.isAvailable` inside `#if canImport(FoundationModels)` + `if #available(iOS 26.0, *)`:
```swift
#if canImport(FoundationModels)
if #available(iOS 26.0, *) {
    self.isOnDeviceAvailable = FoundationModels.SystemLanguageModel.default.isAvailable
}
#endif
```

### Step D: 4-Tier Hybrid Inference Routing
In `13.2.0`, **one unified Apple `LanguageModelSession` API** handles both on-device and cloud Gemini:

1. **Tier 1 — On-Device Apple Foundation Model (`iOS 26.0+`):**
   - Runs `FoundationModels.LanguageModelSession()` directly on the Apple Neural Engine.
   - Zero network calls, zero cost, works in Airplane Mode / dead zones.
   - Tagged as `.onDevice`.
2. **Tier 2 — Firebase `GeminiLanguageModel` via `LanguageModelSession` (`iOS 27.0+`):**
   - Only runs when connected (`!isOfflineModeForced`).
   - Uses `let geminiModel = ai.geminiLanguageModel(name: "gemini-3.5-flash-lite")` passed into `FoundationModels.LanguageModelSession(model: geminiModel)`.
   - Tagged as `.cloudFallback`.
3. **Tier 3 — Classic `GenerativeModel` (`ai.generativeModel(modelName:)`):**
   - Handles devices on `iOS < 27.0` or if Tier 2 throws.
4. **Tier 4 — Direct Gemini REST / Offline Vault:**
   - If all network & on-device calls fail (e.g. offline on a non-AFM device or while Apple Intelligence weights are still downloading), queues cleanly as `.pendingCloudSync` to auto-enrich on reconnect.

### Reference Routing Code

```swift
func runHybridInference(prompt: String, forceOffline: Bool = false) async -> (text: String, isOnDevice: Bool)? {
    // 1. Primary: On-Device Apple Foundation Model (works offline, zero cost)
    #if canImport(FoundationModels)
    if #available(iOS 26.0, *) {
        if FoundationModels.SystemLanguageModel.default.isAvailable {
            do {
                let onDeviceSession = FoundationModels.LanguageModelSession()
                let response = try await onDeviceSession.respond(to: prompt)
                return (response.content, true)
            } catch {
                print("On-device FoundationModels error: \(error)")
            }
        }
    }
    #endif

    // 2. Cloud Fallback: Firebase AI Logic GeminiLanguageModel via Apple LanguageModelSession
    if !forceOffline {
        #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())

        #if canImport(FoundationModels)
        if #available(iOS 27.0, *) {
            do {
                let geminiModel = ai.geminiLanguageModel(name: "gemini-3.5-flash-lite")
                let cloudSession = FoundationModels.LanguageModelSession(model: geminiModel)
                let response = try await cloudSession.respond(to: prompt)
                return (response.content, false)
            } catch {
                print("Firebase GeminiLanguageModel error: \(error)")
            }
        }
        #endif

        // 3. Classic fallback for iOS < 27 devices
        do {
            let model = ai.generativeModel(modelName: "gemini-3.5-flash-lite")
            let response = try await model.generateContent(prompt)
            if let text = response.text {
                return (text, false)
            }
        } catch {
            print("Firebase GenerativeModel error: \(error)")
        }
        #endif
    }

    return nil
}
```

### Critical Compiler & Availability Traps to Avoid
* **Never gate on `#if compiler(>=6.2.3)`:** Xcode 27.2 ships Swift `6.2.0`. Checking `>=6.2.3` evaluates to `false` and silently strips your on-device code out of the binary.
* **Separate `iOS 26.0` and `iOS 27.0` checks:** `LanguageModelSession()` requires `iOS 26.0+`, whereas Firebase `13.2.0`'s `ai.geminiLanguageModel(name:)` and `LanguageModelSession(model:)` require `iOS 27.0+`.

---

## 3. Special Packaging & Build-Push Setup (Xcode Cloud + SPM)

Because `FoundationModels` and `FirebaseAILogic 13.2.0` require the **iOS 27 / Xcode 27.2 SDK** (and Swift 6.1+ package tools), **you cannot resolve or archive this on an older local Mac** (e.g., Xcode 16.x / Swift 6.0.x). Instead, packaging and dependency resolution must happen on the **Xcode Cloud Xcode 27.2 runner**.

### 1. Pin the SPM Package in `project.yml` & `project.pbxproj`
```yaml
packages:
  Firebase:
    url: https://github.com/firebase/firebase-ios-sdk.git
    exactVersion: 13.2.0

targets:
  YourApp:
    dependencies:
      - package: Firebase
        product: FirebaseAILogic
      - package: Firebase
        product: FirebaseAppCheck
      - package: Firebase
        product: FirebaseCore
```

### 2. Why `ci_scripts/ci_post_clone.sh` Is Required
Xcode Cloud runs `xcodebuild -disableAutomaticPackageResolution`. If you commit a `Package.resolved` generated on an older Mac (or without matching `originHash`), Xcode Cloud fails immediately with an out-of-date `Package.resolved` error.

To solve this, [`ci_scripts/ci_post_clone.sh`](../ci_scripts/ci_post_clone.sh) resolves the dependency graph **natively on the Xcode 27.2 runner** before `xcodebuild archive` starts:
1. Creates a temporary SwiftPM manifest in `/tmp/spm_resolver` pinning `firebase-ios-sdk` to `exact: "13.2.0"`.
2. Runs `swift package resolve` using the runner's Xcode 27.2 Swift toolchain.
3. Injects the workspace `originHash` and copies the freshly generated `Package.resolved` into:
   `YourApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.

### 3. `.gitignore` Requirement
Your `.gitignore` **must** allow `Package.resolved` to exist/be tracked cleanly without ignoring `xcshareddata/swiftpm`:
```gitignore
!*.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
```

### 4. Xcode Cloud Workflow & App Store Connect Settings
* **Pin Xcode Version in Workflow:** Set the Xcode Cloud workflow to **Xcode 27.2** (via App Store Connect UI or `PATCH /v1/ciWorkflows/{id}`).
* **App Store Connect Ingestion Requirements (in `project.yml`):**
  * `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon` (with a valid 1024×1024 icon in `Assets.xcassets`)
  * `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO`
  * `INFOPLIST_KEY_NSMicrophoneUsageDescription` & `INFOPLIST_KEY_NSSpeechRecognitionUsageDescription` (if using voice capture)
  * `CURRENT_PROJECT_VERSION`: **Must increase monotonically** on every TestFlight push.

### 5. Standard Build & Push Workflow
1. Bump `CURRENT_PROJECT_VERSION` in `project.yml` and `SiteFlowAI.xcodeproj/project.pbxproj`.
2. Commit and push to `main`:
   ```bash
   git add -A && git commit -m "Describe change (Build N)" && git push origin main
   ```
3. Xcode Cloud automatically triggers on push, runs `ci_post_clone.sh` to resolve Firebase `13.2.0`, archives with Xcode 27.2, and delivers to TestFlight Internal Testing.

---

## 4. On-Device Runtime Verification Checklist

1. **Apple Intelligence Ready:** Settings -> Apple Intelligence & Siri -> enabled, supported English locale, and ~3 GB model weights finished downloading. If `SystemLanguageModel.default.isAvailable` is `false`, inspect `.availability` for `.modelNotReady`.
2. **Offline Test (Airplane Mode):** Enable Airplane Mode (Wi-Fi + Cellular off) -> run inference -> verify structured output returns via on-device NPU (`⚡ AFM ON-DEVICE`).
3. **Online Test (5G / Wi-Fi):** Disable Airplane Mode -> verify Firebase `GeminiLanguageModel` handles cloud fallback cleanly.
