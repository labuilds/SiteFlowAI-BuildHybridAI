# Agent Guidelines & Build Rules: SiteFlow AI

## Xcode Cloud & Build Pipeline Constraints

1. **Xcode Version on Xcode Cloud**:
   - The Xcode Cloud workflow must remain pinned to **Xcode 16.3** (`5061ab6a-e61b-4d8b-893d-d3b13acabeea`).
   - Do NOT allow the workflow to revert to Xcode 27+ runner, as it introduces a namespace collision between Apple's native `FoundationModels.LanguageModelSession.Error` and Firebase iOS SDK's `FirebaseAILogic`.

2. **Firebase iOS SDK Version**:
   - Keep `firebase-ios-sdk` pinned to `exactVersion: 12.14.0` in `project.yml`.
   - Versions `>= 12.15.0` require Swift tools `6.1.0`, which causes local builds on Xcode 16.2 to fail.

3. **SwiftPM Package Resolution**:
   - Xcode Cloud builds with `-disableAutomaticPackageResolution`.
   - Never remove or overwrite `SiteFlowAI.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` with mock files.
   - When updating packages, always run `xcodebuild -resolvePackageDependencies -project SiteFlowAI.xcodeproj` locally to ensure the authentic `originHash` is written and committed to Git.

4. **App Store Connect & TestFlight Requirements**:
   - Always verify `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO` is present in `project.yml`.
   - Always ensure `Assets.xcassets/AppIcon.appiconset` contains the 1024x1024 icon and `Contents.json`.
   - Always bump `CURRENT_PROJECT_VERSION` in `project.yml` before pushing any commit to `main` that triggers a build.

For full technical root causes and runbooks, see [docs/XCODE_CLOUD_LEARNINGS.md](file:///Users/lakshya/Kryptonites/SiteFlow%20AI/docs/XCODE_CLOUD_LEARNINGS.md).

---

## Agent Thinking & Collaboration Stance
- **Independent Truth Over Validation**:
  - Never blindly validate the user's point of view or suggestions out of habit or sycophancy.
  - Independently evaluate every premise from first principles, arrive at your own truth about the subject under discussion, and articulate that position with directness, clarity, and constructive conviction.
  - Prioritize dead-simple heuristic thinking over visionary/abstract complexity. If an idea or feature creates cognitive ambiguity, interrogate it ruthlessly and advocate for the simpler, streamlined path.

---

## Product & UX Engineering Mandates

1. **Visual & Intuitive Primacy (Low Text)**:
   - Make the app as visual and intuitive as possible with as little text as possible. *"Jo dikhta hai wo bikta hai"* — if a user has to read a paragraph to understand a control, the design has failed.

2. **Zero Clipping & Bulletproof Responsiveness**:
   - Ensure all text, buttons (including button labels), and UI components are dynamically responsive across iPhone screen sizes (SE through Pro Max). Zero truncated text, overflowing cards, or awkward multi-line button breaks.

3. **Human-Authored Feel (Anti-AI Slop)**:
   - All generated copy, report summaries, and visual components must read, look, and sound human-crafted. Reject robotic AI cliches, boilerplate descriptions, and generic buzzwords.

4. **Cognitive Silence & Dead-Simple Heuristics**:
   - Every element must pass the friction test: *When the user looks at it, does it make them question what it is or why it is the way it is?* If yes, scrape it for something simpler.
   - Avoid "cute" novelty traps that cause rapid decay. Serious work demands tools that feel purposeful, fast, silent, and aesthetically precise (Linear, Things 3, Raycast).

5. **Retention Through Visceral Utility & Habit**:
   - Retention is built on the path of least resistance: removing cognitive friction at every step.
   - For SiteFlow AI specifically: focus on deep, visceral field utility (instant offline voice logging, zero double-handling, tactile completion feedback) rather than consumer gamification gimmicks.

6. **Perception-First Design & Brutal De-Noising**:
   - Evaluate every text and visual component from the user's perspective and how it impacts their perception.
   - Ruthlessly remove visual noise, redundant frames, nested cards, and decorative fluff. Strive for maximum aesthetic clarity with minimum cognitive load.

7. **End-to-End User Flows & Edge Cases**:
   - Always evaluate the full user journey and edge cases: offline dead zones, empty states, long text inputs, camera permission denials, dynamic type, and extreme outdoor sunlight legibility.

---

## Surrounding Noise Factors & Job Site Realities

Active commercial construction sites present 5 harsh environmental noise vectors that every design and feature must withstand:

1. **Acoustic Noise (85–115 dB Job Sites)**:
   - Hammer drills, generators, HVAC blowers, wind shear on open slabs.
   - **Remedy**: Always configure `AVAudioSession` with `mode: .voiceChat` for hardware directional beamforming and voice isolation (avoid `.measurement` which turns off noise suppression). Force on-device neural recognition (`requiresOnDeviceRecognition = true`). Rely on **heavy haptics** (`UIImpactFeedbackGenerator(style: .heavy)`) rather than audio chimes, because workers wear hearing protection.

2. **Visual & Lighting Noise (Direct Sunlight vs Subterranean Voids)**:
   - 100,000 lux blinding sunlight on top decks vs 5 lux subterranean electrical vaults.
   - **Remedy**: High-contrast ratios (minimum 14:1), vivid saturated telemetry accents (`#FF1A38`, `#FFAA00`, `#00E676`), and zero subtle low-contrast gray-on-white text.

3. **Ergonomic & Motor Noise (PPE Gloves, Dust, Single-Hand Grip)**:
   - Dusty/wet hands, thick leather work gloves, walking on uneven rebar or scaffolding.
   - **Remedy**: Minimum 48x48pt touch targets, bottom-right thumb-zone floating action buttons (FAB), zero complex nested dropdowns, sliders, or multi-tap cascades.

4. **Cognitive & Situational Safety Noise (Active Job Hazards)**:
   - Moving forklifts, overhead crane picks, open edges. A superintendent looking down at a phone screen for >5 seconds is a job site safety hazard.
   - **Remedy**: **The 4-Second Rule**: Tap once, speak while looking at the physical defect, feel the haptic pulse, put the phone back in the vest pocket. Zero fidgeting.

5. **Software & Screen Noise (UI Clutter)**:
   - Competing visual elements on screen distract and slow down field workers.
   - **Remedy**: Brutal subtraction. Single visual focal point per screen, zero decorative fluff or AI boilerplate.
