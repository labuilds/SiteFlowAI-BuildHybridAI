# Legacy Fallback Reference: Firebase iOS SDK `12.19.3` (`HybridModel`)

If you ever need to revert from Firebase `13.2.0` (`GeminiLanguageModel` + `FoundationModels.LanguageModelSession`) back to the `12.19.3` `HybridModel` wrapper:

- **Last Verified Working Commit on `12.19.3`:** `bee837c` (Build 29)
- **Last Verified Valid TestFlight Build on `12.19.3`:** Build 28 (`f304e14`)

---

## How to Revert

1. **Pin `12.19.3` in `project.yml`, `project.pbxproj`, and `ci_scripts/ci_post_clone.sh`:**
   - `project.yml`: `exactVersion: 12.19.3`
   - `ci_scripts/ci_post_clone.sh`: `.package(url: "https://github.com/firebase/firebase-ios-sdk.git", exact: "12.19.3")`
   - `SiteFlowAI.xcodeproj/project.pbxproj`: `version = 12.19.3;`

2. **Restore `HybridModel` Routing in `HybridAIManager.swift`:**
   ```swift
   #if canImport(FoundationModels)
   if #available(iOS 26.0, *) {
       #if canImport(FirebaseAI)
       let ai = FirebaseAI.firebaseAI(backend: .googleAI())
       let cloudModel = ai.generativeModel(modelName: "gemini-3.5-flash-lite")
       let systemModel = FirebaseAI.SystemLanguageModel.default

       if systemModel.isAvailable {
           if !isOfflineModeForced {
               let hybridModel = HybridModel(primary: systemModel, secondary: cloudModel)
               let session = ai.generativeModelSession(model: hybridModel)
               do {
                   let response = try await session.respond(to: prompt)
                   // ...
               } catch {
                   // Fall back to local FoundationModels.LanguageModelSession()
               }
           }
           // Offline fallback
           let nativeSession = FoundationModels.LanguageModelSession()
           let nativeResponse = try await nativeSession.respond(to: prompt)
       }
       #endif
   }
   #endif
   ```
   Or restore directly via git:
   ```bash
   git show bee837c:SiteFlowAI/Services/HybridAIManager.swift > SiteFlowAI/Services/HybridAIManager.swift
   ```
