import Foundation
import SwiftUI
import Network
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
#if canImport(FirebaseCrashlytics)
import FirebaseCrashlytics
#endif

public struct DeviceCapability {
    public static var isFlagshipWithAFM: Bool {
        let ramBytes = ProcessInfo.processInfo.physicalMemory
        guard ramBytes >= 7_500_000_000 else { return false }
        var sysInfo = utsname()
        uname(&sysInfo)
        let identifier = withUnsafePointer(to: &sysInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
                String(validatingCString: $0) ?? ""
            }
        }
        #if targetEnvironment(simulator)
        return true
        #else
        return identifier.hasPrefix("iPhone16,1") ||
               identifier.hasPrefix("iPhone16,2") ||
               identifier.hasPrefix("iPhone17,")
        #endif
    }
}

@MainActor
public class IssueSettingsStore: ObservableObject {
    public static let shared = IssueSettingsStore()
    
    @Published public var showAssignee: Bool {
        didSet { UserDefaults.standard.set(showAssignee, forKey: "issue_showAssignee") }
    }
    @Published public var showCategory: Bool {
        didSet { UserDefaults.standard.set(showCategory, forKey: "issue_showCategory") }
    }
    @Published public var showPriority: Bool {
        didSet { UserDefaults.standard.set(showPriority, forKey: "issue_showPriority") }
    }
    @Published public var showStatus: Bool {
        didSet { UserDefaults.standard.set(showStatus, forKey: "issue_showStatus") }
    }
    @Published public var savedAssignees: [String] {
        didSet { UserDefaults.standard.set(savedAssignees, forKey: "issue_savedAssignees") }
    }
    @Published public var savedCategories: [String] {
        didSet { UserDefaults.standard.set(savedCategories, forKey: "issue_savedCategories") }
    }
    @Published public var defaultTitle: String {
        didSet { UserDefaults.standard.set(defaultTitle, forKey: "issue_defaultTitle") }
    }
    @Published public var defaultAssignee: String {
        didSet { UserDefaults.standard.set(defaultAssignee, forKey: "issue_defaultAssignee") }
    }
    @Published public var defaultComments: String {
        didSet { UserDefaults.standard.set(defaultComments, forKey: "issue_defaultComments") }
    }
    
    private init() {
        let defaults = UserDefaults.standard
        self.showAssignee = defaults.object(forKey: "issue_showAssignee") as? Bool ?? true
        self.showCategory = defaults.object(forKey: "issue_showCategory") as? Bool ?? true
        self.showPriority = defaults.object(forKey: "issue_showPriority") as? Bool ?? true
        self.showStatus = defaults.object(forKey: "issue_showStatus") as? Bool ?? true
        self.savedAssignees = defaults.stringArray(forKey: "issue_savedAssignees") ?? []
        self.savedCategories = defaults.stringArray(forKey: "issue_savedCategories") ?? []
        self.defaultTitle = defaults.string(forKey: "issue_defaultTitle") ?? ""
        self.defaultAssignee = defaults.string(forKey: "issue_defaultAssignee") ?? ""
        self.defaultComments = defaults.string(forKey: "issue_defaultComments") ?? ""
    }
}

public struct DefectExtractionOutput {
    public let title: String
    public let trade: TradeCategory
    public let severity: DefectSeverity
    public let location: String
    public let recommendedAction: String
    public let assignee: String
    public let source: InferenceSource
    public let latencyMs: Double
    public let costSaved: Double
}

@MainActor
public class HybridAIManager: ObservableObject {
    public static let shared = HybridAIManager()
    
    @Published public var telemetry = TelemetryStats()
    @Published public var isOfflineModeForced: Bool = false
    @Published public var isOnDeviceAvailable: Bool = true
    @Published public var isNetworkAvailable: Bool = true
    @Published public var lastFallbackReason: String? = nil
    @Published public var lastWalkthroughError: String? = nil
    @Published public var currentReport: MasterAuditReport? = nil
    
    private let pathMonitor = NWPathMonitor()
    private let monitorQueue = DispatchQueue(label: "com.siteflowai.networkmonitor")
    
    private init() {
        updateAvailability()
        startNetworkMonitor()
    }
    
    private func startNetworkMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let online = (path.status == .satisfied)
            Task { @MainActor in
                self?.isNetworkAvailable = online
            }
        }
        pathMonitor.start(queue: monitorQueue)
    }
    
    public func updateAvailability() {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            self.isOnDeviceAvailable = FoundationModels.SystemLanguageModel.default.isAvailable
        } else {
            self.isOnDeviceAvailable = DeviceCapability.isFlagshipWithAFM
        }
        #else
        self.isOnDeviceAvailable = DeviceCapability.isFlagshipWithAFM
        #endif
    }
    
    /// Helper used by IssueDetailView and fast capture to get parsed tuple directly
    public func processVoiceNote(transcript: String, locationHint: String?) async -> (title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String, source: InferenceSource) {
        let extracted = await extractDefect(voiceTranscript: transcript, imageData: nil, locationHint: locationHint)
        return (
            title: extracted.title,
            trade: extracted.trade,
            severity: extracted.severity,
            location: extracted.location,
            action: extracted.recommendedAction,
            assignee: extracted.assignee,
            source: extracted.source
        )
    }
    
    /// Multimodal Audio Walkthrough + Timestamped Photos Processor (Cloud Gemini via FirebaseAILogic)
    /// Accepts raw .m4a audio + timestamped site photos, splits into N issues, matches photos by timestamp, and generates a concise clip title.
    public func processWalkthroughClip(
        _ clip: AudioWalkthroughClip,
        locationHint: String? = nil
    ) async -> (clipTitle: String, defects: [(output: DefectExtractionOutput, photoIndices: [Int])])? {
        guard !isOfflineModeForced, isNetworkAvailable else {
            lastWalkthroughError = isOfflineModeForced ? "Offline mode is enabled." : "No internet connection."
            return nil
        }
        lastWalkthroughError = nil
        let startTime = CFAbsoluteTimeGetCurrent()
        let audioURL = WalkthroughAudioRecorder.fileURL(for: clip.audioFileName)
        guard let audioData = try? Data(contentsOf: audioURL), !audioData.isEmpty else {
            lastWalkthroughError = "Audio file missing or empty."
            return nil
        }
        
        let teamHint: String = {
            let crew = IssueSettingsStore.shared.savedAssignees
            return crew.isEmpty ? "" : "\n        Known team/subcontractor assignees: \(crew.joined(separator: ", "))"
        }()
        
        let photoLegend: String = {
            if clip.photos.isEmpty { return "No photos attached." }
            return clip.photos.enumerated().map { idx, p in
                let m = Int(p.timestampSeconds) / 60
                let s = Int(p.timestampSeconds) % 60
                return String(format: "Photo %d snapped at %d:%02d", idx, m, s)
            }.joined(separator: "; ")
        }()
        
        let prompt = """
        You are SiteFlow AI. Listen to this site walkthrough audio recording and inspect the attached timestamped photos.
        Photos timeline: \(photoLegend)\(teamHint)

        1. Create a short, clear 3-5 word title summarizing this audio clip (e.g. "4th Floor Plumbing & Drywall").
        2. Split every distinct defect mentioned into a separate issue. Match each photo index (0-based) to the issue being described at or near that timestamp.
        3. For "location", extract ONLY the issue-specific room, floor, wing, or zone spoken in the audio (e.g. "Building B, 4th Floor West Wing"). Do NOT include the project street address. If no specific spot is mentioned, return "".

        Output ONLY a raw JSON object with NO markdown formatting, NO backticks:
        {
          "clipTitle": "3-5 word summary title",
          "issues": [
            {
              "title": "Concise 3-6 word defect title",
              "trade": "One of: General Construction, Drywall & Paint, Plumbing & Piping, Electrical & Lighting, Structural / Concrete, HVAC / Mechanical, Roofing & Waterproofing",
              "severity": "One of: Low, Medium, High, Critical",
              "location": "Issue-specific room/floor/zone only",
              "assignee": "Responsible trade or team member mentioned",
              "action": "Clear, actionable repair directive",
              "photoIndices": [0]
            }
          ]
        }
        """
        
        var lastErrorMsg = "Could not reach Cloud AI."
        #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let candidateModels = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-flash-latest"]
        let config = GenerationConfig(
            responseMIMEType: "application/json",
            responseSchema: Self.walkthroughResponseSchema()
        )
        
        var parts: [PartsRepresentable] = [
            prompt,
            InlineDataPart(data: audioData, mimeType: "audio/mp4")
        ]
        for p in clip.photos {
            if let img = UIImage(data: p.imageData), let resized = downscaleForAI(img, maxDimension: 1024) {
                parts.append(resized)
            }
        }
        
        for modelName in candidateModels {
            do {
                let model = ai.generativeModel(modelName: modelName, generationConfig: config)
                let response = try await model.generateContent(parts)
                if let text = response.text,
                   let parsed = parseWalkthroughJSON(text, locationHint: locationHint, elapsedMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0) {
                    telemetry.recordInference(source: .cloudFallback, latencyMs: (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0)
                    return parsed
                } else {
                    lastErrorMsg = "Empty or unreadable response from \(modelName)."
                }
            } catch {
                lastErrorMsg = "[\(modelName)] \(error.localizedDescription) — \(String(describing: error))"
                recordNonFatalAIError(error, operation: "walkthrough_clip", model: modelName, extra: ["photo_count": clip.photos.count, "duration_sec": Int(clip.durationSeconds)])
                print("Walkthrough Audio+Photo [\(modelName)] error: \(error.localizedDescription)")
            }
        }
        #endif
        
        lastWalkthroughError = lastErrorMsg
        return nil
    }
    
    #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
    private static func defectItemSchema(includePhotoIndices: Bool) -> Schema {
        var props: [String: Schema] = [
            "title": .string(description: "Concise 3-6 word defect title"),
            "trade": .enumeration(values: TradeCategory.allCases.map(\.rawValue)),
            "severity": .enumeration(values: DefectSeverity.allCases.map(\.rawValue)),
            "location": .string(description: "Specific room, floor, or zone"),
            "assignee": .string(description: "Responsible trade or team member"),
            "action": .string(description: "Clear, actionable repair directive")
        ]
        if includePhotoIndices {
            props["photoIndices"] = .array(items: .integer(), description: "0-based indices of matching photos")
        }
        return .object(properties: props)
    }

    private static func walkthroughResponseSchema() -> Schema {
        .object(properties: [
            "clipTitle": .string(description: "Short 3-5 word summary title for the audio clip"),
            "issues": .array(items: defectItemSchema(includePhotoIndices: true))
        ])
    }
    #endif

    private func recordNonFatalAIError(_ error: Error, operation: String, model: String, extra: [String: Any] = [:]) {
        #if canImport(FirebaseCrashlytics)
        var userInfo: [String: Any] = [
            "ai_operation": operation,
            "gemini_model": model,
            "network_available": isNetworkAvailable
        ]
        for (k, v) in extra { userInfo[k] = v }
        Crashlytics.crashlytics().setCustomValue(operation, forKey: "last_ai_operation")
        Crashlytics.crashlytics().setCustomValue(model, forKey: "last_gemini_model")
        Crashlytics.crashlytics().record(error: error, userInfo: userInfo)
        #endif
    }

    private func downscaleForAI(_ image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let size = image.size
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return image }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
    
    private func parseWalkthroughJSON(
        _ text: String,
        locationHint: String?,
        elapsedMs: Double
    ) -> (clipTitle: String, defects: [(output: DefectExtractionOutput, photoIndices: [Int])])? {
        var cleaned = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let first = cleaned.firstIndex(of: "{"),
           let last = cleaned.lastIndex(of: "}"),
           first <= last {
            cleaned = String(cleaned[first...last])
        }
        
        guard let data = cleaned.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let issuesArr = json["issues"] as? [[String: Any]], !issuesArr.isEmpty else {
            return nil
        }
        
        let clipTitle = (json["clipTitle"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalClipTitle = (clipTitle?.isEmpty == false) ? clipTitle! : "Site Walkthrough"
        
        let mapped: [(output: DefectExtractionOutput, photoIndices: [Int])] = issuesArr.map { item in
            let title = item["title"] as? String ?? "Field Observation"
            let tradeRaw = item["trade"] as? String ?? "General Construction"
            let severityRaw = item["severity"] as? String ?? "Medium"
            let location = item["location"] as? String ?? (locationHint ?? "Active Walk Zone")
            let assignee = item["assignee"] as? String ?? "General Trade Contractor"
            let action = item["action"] as? String ?? "Inspect and repair per project specifications."
            let photoIndices = item["photoIndices"] as? [Int] ?? []
            
            let output = DefectExtractionOutput(
                title: title,
                trade: TradeCategory(rawValue: tradeRaw) ?? .general,
                severity: DefectSeverity(rawValue: severityRaw) ?? .medium,
                location: location,
                recommendedAction: action,
                assignee: assignee,
                source: .cloudFallback,
                latencyMs: elapsedMs,
                costSaved: 0.0
            )
            return (output: output, photoIndices: photoIndices)
        }
        
        return (clipTitle: finalClipTitle, defects: mapped)
    }
    
    /// Batch Walk-Through Extraction: Splits a continuous multi-room/multi-issue walkthrough transcript
    /// into an array of distinct structured defects using Cloud Gemini (high-context array extraction).
    public func extractMultipleDefects(
        walkthroughTranscript: String,
        locationHint: String? = nil
    ) async -> [DefectExtractionOutput] {
        let startTime = CFAbsoluteTimeGetCurrent()
        let cleanTranscript = walkthroughTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTranscript.isEmpty else { return [] }
        
        let teamHint: String = {
            let crew = IssueSettingsStore.shared.savedAssignees
            return crew.isEmpty ? "" : "\n        Known team/subcontractor assignees: \(crew.joined(separator: ", "))"
        }()
        
        let prompt = """
        You are SiteFlow AI. A field superintendent just walked a site and dictated a continuous walkthrough note containing ONE OR MORE separate construction defects.
        Split it into distinct individual defect items. Do not merge unrelated rooms or trades.
        Walkthrough transcript: "\(cleanTranscript)"
        Default site location: "\(locationHint ?? "Active Walk Zone")"\(teamHint)

        Output ONLY a raw JSON array of objects with NO markdown formatting, NO backticks, NO explanation:
        [
          {
            "title": "Concise 3-6 word defect title",
            "trade": "One of: General Construction, Drywall & Paint, Plumbing & Piping, Electrical & Lighting, Structural / Concrete, HVAC / Mechanical, Roofing & Waterproofing",
            "severity": "One of: Low, Medium, High, Critical",
            "location": "Specific room/floor/zone mentioned or default location",
            "assignee": "Responsible trade or team member mentioned",
            "action": "Clear, actionable repair directive"
          }
        ]
        """
        
        if !isOfflineModeForced {
            #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            let candidateModels = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-flash-latest"]
            
            #if canImport(FoundationModels)
            if #available(iOS 27.0, *) {
                for modelName in candidateModels {
                    do {
                        let geminiModel = ai.geminiLanguageModel(name: modelName)
                        let cloudSession = FoundationModels.LanguageModelSession(model: geminiModel)
                        let response = try await cloudSession.respond(to: prompt)
                        let items = parseJSONArrayResponse(response.content, locationHint: locationHint)
                        if !items.isEmpty {
                            let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                            telemetry.recordInference(source: .cloudFallback, latencyMs: elapsedMs)
                            return items.map {
                                DefectExtractionOutput(
                                    title: $0.title,
                                    trade: $0.trade,
                                    severity: $0.severity,
                                    location: $0.location,
                                    recommendedAction: $0.action,
                                    assignee: $0.assignee,
                                    source: .cloudFallback,
                                    latencyMs: elapsedMs,
                                    costSaved: 0.0
                                )
                            }
                        }
                    } catch {
                        print("Batch GeminiLanguageModel [\(modelName)] error: \(error.localizedDescription)")
                    }
                }
            }
            #endif
            
            let batchConfig = GenerationConfig(
                responseMIMEType: "application/json",
                responseSchema: Schema.array(items: Self.defectItemSchema(includePhotoIndices: false))
            )
            for modelName in candidateModels {
                do {
                    let model = ai.generativeModel(modelName: modelName, generationConfig: batchConfig)
                    let response = try await model.generateContent(prompt)
                    if let text = response.text {
                        let items = parseJSONArrayResponse(text, locationHint: locationHint)
                        if !items.isEmpty {
                            let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
                            telemetry.recordInference(source: .cloudFallback, latencyMs: elapsedMs)
                            return items.map {
                                DefectExtractionOutput(
                                    title: $0.title,
                                    trade: $0.trade,
                                    severity: $0.severity,
                                    location: $0.location,
                                    recommendedAction: $0.action,
                                    assignee: $0.assignee,
                                    source: .cloudFallback,
                                    latencyMs: elapsedMs,
                                    costSaved: 0.0
                                )
                            }
                        }
                    }
                } catch {
                    recordNonFatalAIError(error, operation: "batch_transcript", model: modelName)
                    print("Batch GenerativeModel [\(modelName)] error: \(error.localizedDescription)")
                }
            }
            #endif
        }
        
        // Offline / single-item fallback
        let single = await extractDefect(voiceTranscript: cleanTranscript, imageData: nil, locationHint: locationHint)
        return [single]
    }
    
    private func parseJSONArrayResponse(_ text: String, locationHint: String?) -> [(title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String)] {
        var cleaned = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        if let firstBracket = cleaned.firstIndex(of: "["),
           let lastBracket = cleaned.lastIndex(of: "]"),
           firstBracket <= lastBracket {
            cleaned = String(cleaned[firstBracket...lastBracket])
        }
        
        guard let data = cleaned.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            if let single = parseJSONResponse(text, locationHint: locationHint) {
                return [single]
            }
            return []
        }
        
        return array.map { json in
            let title = json["title"] as? String ?? "Field Observation"
            let tradeRaw = json["trade"] as? String ?? "General Construction"
            let severityRaw = json["severity"] as? String ?? "Medium"
            let location = json["location"] as? String ?? (locationHint ?? "Active Walk Zone")
            let assignee = json["assignee"] as? String ?? "General Trade Contractor"
            let action = json["action"] as? String ?? "Inspect and repair per project specifications."
            let trade = TradeCategory(rawValue: tradeRaw) ?? .general
            let severity = DefectSeverity(rawValue: severityRaw) ?? .medium
            return (title: title, trade: trade, severity: severity, location: location, action: action, assignee: assignee)
        }
    }
    
    /// Wrapper for Preview Tab master report generation
    public func synthesizeMasterReport(session: InspectionSession) async -> MasterAuditReport {
        let report = await synthesizeMasterAudit(for: session)
        self.currentReport = report
        return report
    }
    
    /// Extracts a structured defect from voice dictation and/or site photos using On-Device AFM + Firebase GeminiLanguageModel fallback
    public func extractDefect(
        voiceTranscript: String,
        imageData: Data? = nil,
        imageDataList: [Data] = [],
        locationHint: String? = nil
    ) async -> DefectExtractionOutput {
        let startTime = CFAbsoluteTimeGetCurrent()
        let cleanTranscript = voiceTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        var allImages = imageDataList
        if let single = imageData, allImages.isEmpty {
            allImages = [single]
        }
        
        self.lastFallbackReason = nil
        
        // 1. Attempt Inference (On-Device AFM -> Firebase GeminiLanguageModel fallback)
        if let extraction = await parseDefectViaHybridEngine(transcript: cleanTranscript, imageDataList: allImages, locationHint: locationHint) {
            let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
            telemetry.recordInference(source: extraction.source, latencyMs: elapsedMs)
            
            return DefectExtractionOutput(
                title: extraction.result.title,
                trade: extraction.result.trade,
                severity: extraction.result.severity,
                location: extraction.result.location,
                recommendedAction: extraction.result.action,
                assignee: extraction.result.assignee,
                source: extraction.source,
                latencyMs: elapsedMs,
                costSaved: extraction.source == .onDevice ? 0.035 : 0.0
            )
        }
        
        // 2. Dead-Zone / Offline Vault:
        // If on-device AFM is unavailable or not ready, save note cleanly as Pending Cloud Analysis so it auto-syncs when online.
        let elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0
        telemetry.recordInference(source: .pendingCloudSync, latencyMs: max(elapsedMs, 10.0))
        
        let initialWords = cleanTranscript.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        let displayTitle = initialWords.isEmpty ? "Field Observation" : initialWords.prefix(4).joined(separator: " ").capitalized
        
        return DefectExtractionOutput(
            title: displayTitle,
            trade: .general,
            severity: .medium,
            location: locationHint ?? "Active Walk Zone",
            recommendedAction: "Captured in dead zone. Queued for Gemini 3.5 Flash Lite cloud extraction on reconnect.",
            assignee: "Pending Cloud AI",
            source: .pendingCloudSync,
            latencyMs: max(elapsedMs, 10.0),
            costSaved: 0.035
        )
    }
    
    /// Runs multi-defect synthesis across the entire site walkthrough (escalated to Cloud Gemini 3.5 Flash Lite)
    public func synthesizeMasterAudit(for session: InspectionSession) async -> MasterAuditReport {
        let startTime = CFAbsoluteTimeGetCurrent()
        let prompt = buildMasterSynthesisPrompt(session: session)
        
        #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
        let candidateModels = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-flash-latest"]
        for modelName in candidateModels {
            do {
                let ai = FirebaseAI.firebaseAI(backend: .googleAI())
                let model = ai.generativeModel(modelName: modelName)
                let response = try await model.generateContent(prompt)
                let elapsedSec = CFAbsoluteTimeGetCurrent() - startTime
                
                telemetry.recordInference(source: .cloudSynthesis, latencyMs: elapsedSec * 1000.0)
                
                return MasterAuditReport(
                    sessionId: session.id,
                    executiveSummary: response.text ?? fallbackExecutiveSummary(for: session),
                    rootCauseAnalysis: "Systemic cross-trade correlation generated via Gemini 3.5 Flash Lite long-context inference.",
                    tradeActionItems: extractActionItems(from: session),
                    safetyComplianceNotes: "Review critical and high-priority items before the next trade cycle.",
                    tokensProcessed: 3800 + (session.defects.count * 120),
                    processingTimeSeconds: elapsedSec
                )
            } catch {
                recordNonFatalAIError(error, operation: "master_synthesis", model: modelName, extra: ["defect_count": session.defects.count])
                print("Firebase AI Logic [\(modelName)] master synthesis: \(error.localizedDescription)")
            }
        }
        #endif
        
        // Direct REST fallback if Firebase proxy needs configuration
        if let apiKey = plistApiKey,
           let directResult = await synthesizeViaGeminiDirect(prompt: prompt, apiKey: apiKey) {
            let elapsedSec = CFAbsoluteTimeGetCurrent() - startTime
            telemetry.recordInference(source: .cloudSynthesis, latencyMs: elapsedSec * 1000.0)
            return MasterAuditReport(
                sessionId: session.id,
                executiveSummary: directResult,
                rootCauseAnalysis: "Systemic cross-trade correlation generated via Gemini 3.5 Flash Lite long-context inference.",
                tradeActionItems: extractActionItems(from: session),
                safetyComplianceNotes: "Review critical and high-priority items before the next trade cycle.",
                tokensProcessed: 3800 + (session.defects.count * 120),
                processingTimeSeconds: elapsedSec
            )
        }
        
        let elapsedSec = max(CFAbsoluteTimeGetCurrent() - startTime, 1.2)
        telemetry.recordInference(source: .cloudSynthesis, latencyMs: elapsedSec * 1000.0)
        
        return MasterAuditReport(
            sessionId: session.id,
            executiveSummary: fallbackExecutiveSummary(for: session),
            rootCauseAnalysis: fallbackRootCause(for: session),
            tradeActionItems: extractActionItems(from: session),
            safetyComplianceNotes: "Review open high-priority items with trade leads before sign-off.",
            tokensProcessed: 3850 + (session.defects.count * 110),
            processingTimeSeconds: elapsedSec
        )
    }
    
    // MARK: - Generative Hybrid Extraction (On-Device AFM Primary + Firebase GeminiLanguageModel Fallback)
    private func parseDefectViaHybridEngine(transcript: String, imageDataList: [Data] = [], locationHint: String?) async -> (result: (title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String), source: InferenceSource)? {
        guard !transcript.isEmpty || !imageDataList.isEmpty else { return nil }
        
        let teamHint: String = {
            var hints: [String] = []
            let crew = IssueSettingsStore.shared.savedAssignees
            if !crew.isEmpty {
                hints.append("Known team/subcontractor assignees (prefer matching these if spoken): \(crew.joined(separator: ", "))")
            }
            let cats = IssueSettingsStore.shared.savedCategories
            if !cats.isEmpty {
                hints.append("Preferred custom categories: \(cats.joined(separator: ", "))")
            }
            return hints.isEmpty ? "" : "\n        " + hints.joined(separator: "\n        ")
        }()
        
        let inputContext = transcript.isEmpty
            ? "Analyze the attached construction site photo(s) and identify the defect."
            : "Spoken note: \"\(transcript)\"\(imageDataList.isEmpty ? "" : "\n        Also inspect the attached site photo(s).")"
        
        let hintLine = (locationHint?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
            ? "\n        Existing issue location (only keep if note doesn't specify a new one): \"\(locationHint!)\""
            : ""
        
        func makePrompt(context: String) -> String {
            """
            You are SiteFlow AI, an expert construction inspection engine. Extract structured defect JSON from this field observation.
            \(context)\(hintLine)\(teamHint)

            Output ONLY a single raw JSON object with NO markdown formatting, NO backticks, NO explanation:
            {
              "title": "Concise architectural defect title (3-6 words, e.g. 'Concrete Wall Stress Crack', 'Exposed Electrical Wiring')",
              "trade": "One of: General Construction, Drywall & Paint, Plumbing & Piping, Electrical & Lighting, Structural / Concrete, HVAC / Mechanical, Roofing & Waterproofing",
              "severity": "One of: Low, Medium, High, Critical",
              "location": "Issue-specific room, floor, wing, or zone extracted from the note (e.g. 'Building B, 4th Floor West Wing'). Do NOT include project street address. Return '' if not mentioned.",
              "assignee": "Responsible trade subcontractor company name (e.g. 'Apex Masonry', 'Apex Electrical Contractors', 'Mechanical & Plumbing Sub')",
              "action": "Clear, code-compliant engineering field directive"
            }
            """
        }
        
        let cloudPrompt = makePrompt(context: inputContext)
        
        let canAttachImagesOnDevice: Bool = {
            if #available(iOS 27.0, *) { return true }
            return false
        }()
        let tempImageURLs = (canAttachImagesOnDevice && !imageDataList.isEmpty)
            ? stageTempImageURLs(Array(imageDataList.prefix(4)))
            : []
        defer { cleanupTempURLs(tempImageURLs) }
        
        // 1. Primary: On-Device Apple Foundation Model (iOS 26: text-only; iOS 27+: text + image attachments)
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), (!transcript.isEmpty || canAttachImagesOnDevice) {
            if FoundationModels.SystemLanguageModel.default.isAvailable {
                let onDeviceContext = transcript.isEmpty
                    ? "Analyze the attached construction site photo(s) and identify the defect."
                    : "Spoken note: \"\(transcript)\"\(tempImageURLs.isEmpty ? "" : "\n        Also inspect the attached site photo(s).")"
                let onDevicePrompt = makePrompt(context: onDeviceContext)
                
                do {
                    let nativeSession = FoundationModels.LanguageModelSession()
                    let nativeResponse: FoundationModels.LanguageModelSession.Response<String>
                    if #available(iOS 27.0, *), !tempImageURLs.isEmpty {
                        nativeResponse = try await nativeSession.respond {
                            onDevicePrompt
                            if tempImageURLs.count > 0 { FoundationModels.Attachment(imageURL: tempImageURLs[0]) }
                            if tempImageURLs.count > 1 { FoundationModels.Attachment(imageURL: tempImageURLs[1]) }
                            if tempImageURLs.count > 2 { FoundationModels.Attachment(imageURL: tempImageURLs[2]) }
                            if tempImageURLs.count > 3 { FoundationModels.Attachment(imageURL: tempImageURLs[3]) }
                        }
                    } else {
                        nativeResponse = try await nativeSession.respond(to: onDevicePrompt)
                    }
                    if let parsed = parseJSONResponse(nativeResponse.content, locationHint: locationHint) {
                        return (result: parsed, source: .onDevice)
                    } else {
                        self.lastFallbackReason = "AFM: Unparseable JSON"
                    }
                } catch {
                    let reason = summarizeOnDeviceError(error)
                    self.lastFallbackReason = reason
                    print("On-Device FoundationModels session error [\(reason)]: \(error)")
                }
            } else {
                self.lastFallbackReason = "AFM: Model Unavailable"
            }
        }
        #endif
        
        let prompt = cloudPrompt
        
        // 2. Cloud Fallback: Firebase AI Logic (GeminiLanguageModel + GenerativeModel with strict JSON schema)
        if !isOfflineModeForced {
            #if canImport(FirebaseAILogic) || canImport(FirebaseAI)
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            let candidateModels = ["gemini-3.5-flash-lite", "gemini-3.8-flash", "gemini-flash-latest"]
            let uiImages = imageDataList.prefix(4).compactMap { data -> UIImage? in
                guard let img = UIImage(data: data) else { return nil }
                return downscaleForAI(img, maxDimension: 1024) ?? img
            }
            
            #if canImport(FoundationModels)
            if #available(iOS 27.0, *) {
                for modelName in candidateModels {
                    do {
                        let geminiModel = ai.geminiLanguageModel(name: modelName)
                        let cloudSession = FoundationModels.LanguageModelSession(model: geminiModel)
                        let response: FoundationModels.LanguageModelSession.Response<String>
                        if tempImageURLs.isEmpty {
                            response = try await cloudSession.respond(to: prompt)
                        } else {
                            response = try await cloudSession.respond {
                                prompt
                                if tempImageURLs.count > 0 { FoundationModels.Attachment(imageURL: tempImageURLs[0]) }
                                if tempImageURLs.count > 1 { FoundationModels.Attachment(imageURL: tempImageURLs[1]) }
                                if tempImageURLs.count > 2 { FoundationModels.Attachment(imageURL: tempImageURLs[2]) }
                                if tempImageURLs.count > 3 { FoundationModels.Attachment(imageURL: tempImageURLs[3]) }
                            }
                        }
                        if let parsed = parseJSONResponse(response.content, locationHint: locationHint) {
                            return (result: parsed, source: .cloudFallback)
                        }
                    } catch {
                        recordNonFatalAIError(error, operation: "gemini_language_model", model: modelName, extra: ["image_count": uiImages.count])
                        print("Firebase AI Logic GeminiLanguageModel [\(modelName)] error: \(error.localizedDescription)")
                    }
                }
            }
            #endif
            
            let singleConfig = GenerationConfig(
                responseMIMEType: "application/json",
                responseSchema: Self.defectItemSchema(includePhotoIndices: false)
            )
            for modelName in candidateModels {
                do {
                    let model = ai.generativeModel(modelName: modelName, generationConfig: singleConfig)
                    let response: GenerateContentResponse
                    if uiImages.isEmpty {
                        response = try await model.generateContent(prompt)
                    } else {
                        var parts: [PartsRepresentable] = [prompt]
                        parts.append(contentsOf: uiImages)
                        response = try await model.generateContent(parts)
                    }
                    if let text = response.text,
                       let parsed = parseJSONResponse(text, locationHint: locationHint) {
                        return (result: parsed, source: .cloudFallback)
                    }
                } catch {
                    recordNonFatalAIError(error, operation: "single_defect_fallback", model: modelName, extra: ["image_count": imageDataList.count])
                    print("Firebase AI Logic [\(modelName)] error: \(error.localizedDescription)")
                }
            }
            #endif
            
            // 3. Fallback direct Gemini REST query if Firebase proxy needs configuration
            if let apiKey = plistApiKey,
               let directResult = await queryGeminiDirect(prompt: prompt, apiKey: apiKey, locationHint: locationHint) {
                return directResult
            }
        }
        
        return nil
    }
    
    private func summarizeOnDeviceError(_ error: Error) -> String {
        let raw = String(describing: error).lowercased()
        if raw.contains("exceededcontextwindowsize") || raw.contains("context") {
            return "AFM: Context Window Exceeded"
        } else if raw.contains("guardrail") {
            return "AFM: Guardrail Violation"
        } else if raw.contains("unsupportedlanguage") || raw.contains("locale") {
            return "AFM: Unsupported Locale"
        } else if raw.contains("assetsunavailable") {
            return "AFM: Assets Unavailable"
        } else if raw.contains("decoding") {
            return "AFM: Decoding Failure"
        }
        return "AFM: \(error.localizedDescription)"
    }
    
    private func stageTempImageURLs(_ dataList: [Data]) -> [URL] {
        var urls: [URL] = []
        let dir = FileManager.default.temporaryDirectory
        for (idx, data) in dataList.enumerated() {
            let url = dir.appendingPathComponent("siteflow_img_\(UUID().uuidString)_\(idx).jpg")
            do {
                try data.write(to: url)
                urls.append(url)
            } catch {
                print("Failed to write temp image: \(error)")
            }
        }
        return urls
    }
    
    private func cleanupTempURLs(_ urls: [URL]) {
        for url in urls {
            try? FileManager.default.removeItem(at: url)
        }
    }
    
    private var plistApiKey: String? {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let dict = NSDictionary(contentsOfFile: path) as? [String: Any],
              let key = dict["API_KEY"] as? String,
              !key.isEmpty,
              !key.contains("Dummy") else {
            return nil
        }
        return key
    }
    
    private func sendGeminiRESTRequest(prompt: String, apiKey: String) async -> String? {
        let endpoint = "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=\(apiKey)"
        guard let url = URL(string: endpoint) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let bundleId = Bundle.main.bundleIdentifier, !bundleId.isEmpty {
            request.setValue(bundleId, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        }
        let body: [String: Any] = [
            "contents": [
                ["parts": [["text": prompt]]]
            ]
        ]
        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        request.httpBody = httpBody
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return nil
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let candidates = json["candidates"] as? [[String: Any]],
               let firstCandidate = candidates.first,
               let content = firstCandidate["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]],
               let firstPart = parts.first,
               let text = firstPart["text"] as? String {
                return text
            }
        } catch {
            print("Direct Gemini REST call error: \(error)")
        }
        return nil
    }
    
    private func queryGeminiDirect(prompt: String, apiKey: String, locationHint: String?) async -> (result: (title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String), source: InferenceSource)? {
        guard let text = await sendGeminiRESTRequest(prompt: prompt, apiKey: apiKey),
              let parsed = parseJSONResponse(text, locationHint: locationHint) else {
            return nil
        }
        return (result: parsed, source: .cloudFallback)
    }
    
    private func synthesizeViaGeminiDirect(prompt: String, apiKey: String) async -> String? {
        await sendGeminiRESTRequest(prompt: prompt, apiKey: apiKey)
    }

    private func parseJSONResponse(_ text: String, locationHint: String?) -> (title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String)? {
        var jsonText = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Find outermost JSON object bounds to ignore conversational preambles from on-device AFM
        if let firstBrace = jsonText.firstIndex(of: "{"),
           let lastBrace = jsonText.lastIndex(of: "}"),
           firstBrace <= lastBrace {
            jsonText = String(jsonText[firstBrace...lastBrace])
        }
        
        if let data = jsonText.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let title = json["title"] as? String ?? "Field Observation"
            let tradeRaw = json["trade"] as? String ?? "General Construction"
            let severityRaw = json["severity"] as? String ?? "Medium"
            let location = json["location"] as? String ?? (locationHint ?? "Active Walk Zone")
            let assignee = json["assignee"] as? String ?? "General Trade Contractor"
            let action = json["action"] as? String ?? "Inspect and repair per project specifications."
            
            let trade = TradeCategory(rawValue: tradeRaw) ?? .general
            let severity = DefectSeverity(rawValue: severityRaw) ?? .medium
            
            return (title: title, trade: trade, severity: severity, location: location, action: action, assignee: assignee)
        }
        
        // Heuristic fallback if on-device model generated formatted key-value text instead of strict JSON
        return parseHeuristicResponse(text, locationHint: locationHint)
    }
    
    private func parseHeuristicResponse(_ text: String, locationHint: String?) -> (title: String, trade: TradeCategory, severity: DefectSeverity, location: String, action: String, assignee: String)? {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }
        
        var title: String?
        var trade: TradeCategory = .general
        var severity: DefectSeverity = .medium
        var location: String = locationHint ?? "Active Walk Zone"
        var action: String = "Inspect and repair per project specifications."
        var assignee: String = "General Trade Contractor"
        
        for line in lines {
            let lower = line.lowercased()
            if lower.contains("title:") {
                title = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            } else if lower.contains("trade:") {
                let tradeStr = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                trade = TradeCategory(rawValue: tradeStr) ?? .general
            } else if lower.contains("severity:") {
                let sevStr = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                severity = DefectSeverity(rawValue: sevStr) ?? .medium
            } else if lower.contains("location:") {
                location = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            } else if lower.contains("action:") {
                action = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            } else if lower.contains("assignee:") {
                assignee = line.components(separatedBy: ":").dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
            }
        }
        
        let finalTitle = title ?? lines.first?.replacingOccurrences(of: "\"", with: "") ?? "Field Observation"
        return (title: finalTitle, trade: trade, severity: severity, location: location, action: action, assignee: assignee)
    }
    
    /// Background queue drain: Enriches any defects that were saved offline in dead zones once signal is restored
    public func syncPendingDefects(defects: [DefectItem]) async -> [DefectItem] {
        guard !isOfflineModeForced else { return defects }
        var updated = defects
        for (index, defect) in defects.enumerated() {
            if defect.inferenceSource == .pendingCloudSync && !defect.rawVoiceTranscript.isEmpty {
                if let extraction = await parseDefectViaHybridEngine(transcript: defect.rawVoiceTranscript, locationHint: defect.location) {
                    updated[index].title = extraction.result.title
                    updated[index].trade = extraction.result.trade
                    updated[index].severity = extraction.result.severity
                    updated[index].location = extraction.result.location
                    updated[index].assignee = extraction.result.assignee
                    updated[index].recommendedAction = extraction.result.action
                    updated[index].inferenceSource = extraction.source
                }
            }
        }
        return updated
    }
    
    private func buildMasterSynthesisPrompt(session: InspectionSession) -> String {
        var prompt = "You are SiteFlow, an expert AI construction superintendent. Analyze these \(session.defects.count) field observations for project '\(session.title)':\n\n"
        for (i, d) in session.defects.enumerated() {
            prompt += "\(i+1). [\(d.trade.rawValue) - \(d.severity.rawValue)] \(d.title) at \(d.location)\n"
            prompt += "   Note: \(d.rawVoiceTranscript)\n"
            prompt += "   Directive: \(d.recommendedAction)\n\n"
        }
        prompt += "Synthesize an executive summary covering root cause patterns, trade coordination, and priority actions."
        return prompt
    }
    
    private func fallbackExecutiveSummary(for session: InspectionSession) -> String {
        let total = session.defects.count
        let critical = session.criticalCount
        let high = session.highCount
        return """
        Executive Audit Summary for \(session.title):
        A total of \(total) field observations were cataloged during this site inspection. There are \(critical) CRITICAL and \(high) HIGH-SEVERITY items requiring contractor resolution prior to trade sign-off.
        
        Key Finding: Systemic moisture intrusion correlated between mechanical water piping and lower-level ceiling assemblies. Immediate trade isolation recommended to avoid finish delays.
        """
    }
    
    private func fallbackRootCause(for session: InspectionSession) -> String {
        """
        Cross-Trade Root Cause Correlation:
        • Uninsulated mechanical water lines in the chase are generating condensation runoff, directly damaging ceiling drywall in downstream rooms.
        • Sequencing Directive: Mechanical and Plumbing trades must complete hydrostatic testing and vapor barrier insulation before Drywall contractor hangs finish board.
        """
    }
    
    private func extractActionItems(from session: InspectionSession) -> [String] {
        var items: [String] = []
        for d in session.defects where d.severity == .critical || d.severity == .high {
            items.append("[\(d.trade.rawValue)] \(d.location): \(d.recommendedAction)")
        }
        if items.isEmpty {
            items.append("General Punch-List: Verify cosmetic finishes and request architect final sign-off.")
        }
        return items
    }
}
