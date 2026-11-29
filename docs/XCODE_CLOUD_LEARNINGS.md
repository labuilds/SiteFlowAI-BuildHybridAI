# Xcode Cloud, SwiftPM & Firebase AI Logic: CI/CD Runbook & Learnings

This document records the exact root causes, debugging patterns, and solutions discovered while configuring **Xcode Cloud CI/CD** for **SiteFlow AI** using the **Firebase AI Logic (`FirebaseAILogic`)** Swift SDK and App Store Connect TestFlight automation.

---

## 1. FirebaseAILogic vs Xcode Cloud macOS / Xcode Runner Versions

### Symptom & Compiler Error:
```text
Type 'LanguageModelSession' does not conform to protocol '_ModelSession'
(LanguageModelSession+ModelSession.swift:22)

'any' has no effect on concrete type 'LanguageModelSession.Error'
(LanguageModelSession+ModelSession.swift:95)

'Error' is only available in iOS 27.0 or newer
(LanguageModelSession+ModelSession.swift:95)

Initializer 'init(_:bufferingPolicy:)' requires the types 'LanguageModelSession.Error' and 'any Error' be equivalent
(LanguageModelSession+ModelSession.swift:96)

Cannot convert value of type 'any Error' to expected argument type 'LanguageModelSession.Error'
(LanguageModelSession+ModelSession.swift:101)
```

### Root Cause:
* By default, newly configured Xcode Cloud workflows may run on the latest preview/beta toolchain (e.g. **Xcode 27 runner**).
* In Apple's iOS 27 SDK, Apple introduced a native Foundation / OS level `FoundationModels.LanguageModelSession.Error` symbol with an `iOS 27.0` availability gate.
* When compiling the Firebase iOS SDK's `FirebaseAILogic` component, the compiler attempts to resolve `LanguageModelSession.Error` to Apple's new native symbol instead of the SDK's internal generic protocol, producing fatal type equivalence and OS availability errors.

### Solution:
* Pin the Xcode Cloud workflow to **Xcode 16.3** via the App Store Connect REST API:
  ```http
  PATCH https://api.appstoreconnect.apple.com/v1/ciWorkflows/{WORKFLOW_ID}
  Authorization: Bearer <ASC_JWT_TOKEN>
  Content-Type: application/json

  {
    "data": {
      "type": "ciWorkflows",
      "id": "<WORKFLOW_ID>",
      "attributes": {
        "xcodeVersion": "5061ab6a-e61b-4d8b-893d-d3b13acabeea"
      }
    }
  }
  ```
  *(Note: `5061ab6a-e61b-4d8b-893d-d3b13acabeea` corresponds to Xcode 16.3 on Apple's CI runner list).*

---

## 2. Firebase iOS SDK Version Compatibility with Local & CI Toolchains

### Observation:
* `firebase-ios-sdk >= 12.15.0` specifies `// swift-tools-version: 6.1.0`.
* Local developer machines on Xcode 16.2 only provide Swift tools version `6.0.0`, causing package resolution to fail locally with:
  ```text
  package 'firebase-ios-sdk' @ 12.19.3 is using Swift tools version 6.1.0 but the installed version is 6.0.0
  ```
* Conversely, pinning `exactVersion: 12.14.0` in `project.yml` targets Swift tools version `6.0.0`. It compiles cleanly on both local Xcode 16.2 and Xcode Cloud 16.3 without namespace collisions.

---

## 3. SwiftPM `Package.resolved` & `-disableAutomaticPackageResolution`

### Symptom & Build Failure:
```text
Could not resolve package dependencies: a resolved file is required when automatic dependency resolution is disabled and should be placed at .../Package.resolved. Running resolver because the following dependencies were added: 'firebase-ios-sdk'
```
or:
```text
an out-of-date resolved file was detected at .../Package.resolved... automatic dependency resolution is disabled
```

### Root Cause:
* Xcode Cloud runs `xcodebuild` with `-disableAutomaticPackageResolution` for deterministic builds.
* Xcode validates that `Package.resolved` exists inside `.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.
* Furthermore, Xcode computes a cryptographic `originHash` against the package definitions in `project.pbxproj`. If `Package.resolved` is handwritten, dummy-generated, or stale, the hashes do not match and `xcodebuild` fails immediately.

### Solution:
1. **Never delete or override `Package.resolved`** with a generic template in `ci_scripts/ci_post_clone.sh`.
2. Generate the authentic `Package.resolved` using native tools:
   ```bash
   xcodegen generate
   xcodebuild -resolvePackageDependencies -project SiteFlowAI.xcodeproj
   ```
3. Commit `SiteFlowAI.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` into Git.
4. Ensure `.gitignore` does NOT ignore this file:
   ```gitignore
   *.xcworkspace
   !*.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
   ```

---

## 4. App Store Connect & TestFlight Ingestion Checklist

### Symptom:
```text
Preparing build for App Store Connect failed (category: PrepareBuildForAppStoreConnect)
```

### Mandatory Requirements:
1. **1024x1024 RGB App Icon**:
   - Must contain a valid 1024x1024 PNG with color profile (sRGB or Display P3, NO alpha channel recommended).
   - Placed in `Assets.xcassets/AppIcon.appiconset/AppIcon-512@2x.png` with standard `Contents.json`.
   - `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon` set in target build settings.
2. **Export Compliance Declaration**:
   - Missing compliance declaration blocks automated TestFlight delivery.
   - Configure in build settings / Info.plist:
     ```yaml
     INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO
     ```
3. **Monotonically Increasing Build Version**:
   - App Store Connect rejects re-uploaded builds with identical `CFBundleVersion` / `CURRENT_PROJECT_VERSION`. Always increment before pushing to `main`.
4. **Automated Internal Group Assignment**:
   - To immediately make the build available to testers without manual dashboard steps, call the ASC API:
     ```http
     POST https://api.appstoreconnect.apple.com/v1/betaGroups/{GROUP_ID}/relationships/builds
     Content-Type: application/json

     {
       "data": [
         {
           "type": "builds",
           "id": "<BUILD_ID>"
         }
       ]
     }
     ```

---

## 5. Verification Commands

* **Check build status**:
  ```bash
  python3 -c "
  import jwt, time, requests
  # Generate token and query https://api.appstoreconnect.apple.com/v1/builds?filter[app]=<APP_ID>&limit=1
  "
  ```
* **Verify processing state**: Expect `processingState == "VALID"`.
