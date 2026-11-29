import Foundation
import SwiftUI

public enum DefectStatus: String, Codable, CaseIterable {
    case open = "Open"
    case inProgress = "In Progress"
    case resolved = "Resolved"
    
    public var badgeColor: Color {
        switch self {
        case .open: return Color(red: 0.42, green: 0.47, blue: 0.55) // Neutral Slate (reserves Red/Orange for severity)
        case .inProgress: return Color(red: 0.15, green: 0.45, blue: 0.85) // Blue
        case .resolved: return Color(red: 0.1, green: 0.65, blue: 0.35) // Emerald
        }
    }
}

public enum DefectSeverity: String, Codable, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"
    
    public var color: Color {
        switch self {
        case .low: return Color(red: 0.1, green: 0.65, blue: 0.35)
        case .medium: return Color(red: 0.85, green: 0.55, blue: 0.05)
        case .high: return Color(red: 0.9, green: 0.35, blue: 0.1)
        case .critical: return Color(red: 0.85, green: 0.15, blue: 0.15)
        }
    }
    
    public var iconName: String {
        switch self {
        case .low: return "arrow.down.circle.fill"
        case .medium: return "circle.fill"
        case .high: return "exclamationmark.triangle.fill"
        case .critical: return "flame.fill"
        }
    }
}

public enum TradeCategory: String, Codable, CaseIterable {
    case general = "General Construction"
    case drywallFinishing = "Drywall & Paint"
    case plumbing = "Plumbing & Piping"
    case electrical = "Electrical & Lighting"
    case structural = "Structural / Concrete"
    case hvac = "HVAC / Mechanical"
    case roofing = "Roofing & Waterproofing"
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = TradeCategory(rawValue: raw) ?? .general
    }
    
    public var iconName: String {
        switch self {
        case .general: return "hammer.fill"
        case .drywallFinishing: return "paintbrush.fill"
        case .plumbing: return "drop.fill"
        case .electrical: return "bolt.fill"
        case .structural: return "building.columns.fill"
        case .hvac: return "fanblades.fill"
        case .roofing: return "house.fill"
        }
    }
}

public enum InferenceSource: String, Codable {
    case onDevice = "⚡ On-Device"
    case cloudFallback = "☁️ Gemini 3.5 Flash Lite"
    case cloudSynthesis = "☁️ Cloud Gemini"
    case pendingCloudSync = "⏳ Queued for Cloud AI"
    
    public var badgeColor: Color {
        switch self {
        case .onDevice: return Color(red: 0.0, green: 0.9, blue: 0.46) // Verde Corse
        case .cloudFallback: return Color(red: 1.0, green: 0.67, blue: 0.0) // Modena Amber
        case .cloudSynthesis: return Color(red: 0.2, green: 0.6, blue: 1.0)
        case .pendingCloudSync: return Color(red: 0.55, green: 0.6, blue: 0.7)
        }
    }
    
    public var displayTag: String {
        switch self {
        case .onDevice: return "AFM ON-DEVICE"
        case .cloudFallback: return "GEMINI 3.5 CLOUD"
        case .cloudSynthesis: return "GEMINI SYNTHESIS"
        case .pendingCloudSync: return "DEAD-ZONE QUEUE"
        }
    }
    
    public var modelDisplayName: String {
        switch self {
        case .onDevice: return "Apple Foundation Model (On-Device NPU)"
        case .cloudFallback: return "Gemini 3.5 Flash Lite (Cloud Fallback)"
        case .cloudSynthesis: return "Gemini 3.5 Flash Lite (Synthesis)"
        case .pendingCloudSync: return "Offline Vault (Sync on Reconnect)"
        }
    }
}

public struct DefectItem: Identifiable, Codable, Hashable {
    public var id: String
    public var title: String
    public var trade: TradeCategory
    public var severity: DefectSeverity
    public var location: String
    public var recommendedAction: String
    public var notes: String
    public var assignee: String
    public var status: DefectStatus
    public var rawVoiceTranscript: String
    public var inferenceSource: InferenceSource
    public var createdAt: Date
    public var isResolved: Bool {
        get { status == .resolved }
        set { status = newValue ? .resolved : .open }
    }
    public var photoDataList: [Data]
    
    public init(
        id: String = UUID().uuidString,
        title: String,
        trade: TradeCategory = .general,
        severity: DefectSeverity = .medium,
        location: String = "Building Site",
        recommendedAction: String = "Inspect and repair",
        notes: String = "",
        assignee: String = "Unassigned",
        status: DefectStatus = .open,
        rawVoiceTranscript: String = "",
        inferenceSource: InferenceSource = .onDevice,
        createdAt: Date = Date(),
        photoDataList: [Data] = []
    ) {
        self.id = id
        self.title = title
        self.trade = trade
        self.severity = severity
        self.location = location
        self.recommendedAction = recommendedAction
        self.notes = notes
        self.assignee = assignee
        self.status = status
        self.rawVoiceTranscript = rawVoiceTranscript
        self.inferenceSource = inferenceSource
        self.createdAt = createdAt
        self.photoDataList = photoDataList
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, title, trade, severity, location, recommendedAction, notes, assignee, status
        case rawVoiceTranscript, inferenceSource, createdAt
        case photoFiles, photoDataList
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        trade = try c.decodeIfPresent(TradeCategory.self, forKey: .trade) ?? .general
        severity = try c.decodeIfPresent(DefectSeverity.self, forKey: .severity) ?? .medium
        location = try c.decodeIfPresent(String.self, forKey: .location) ?? "Building Site"
        recommendedAction = try c.decodeIfPresent(String.self, forKey: .recommendedAction) ?? "Inspect and repair"
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        assignee = try c.decodeIfPresent(String.self, forKey: .assignee) ?? "Unassigned"
        status = try c.decodeIfPresent(DefectStatus.self, forKey: .status) ?? .open
        rawVoiceTranscript = try c.decodeIfPresent(String.self, forKey: .rawVoiceTranscript) ?? ""
        inferenceSource = try c.decodeIfPresent(InferenceSource.self, forKey: .inferenceSource) ?? .onDevice
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        if let files = try c.decodeIfPresent([String].self, forKey: .photoFiles) {
            photoDataList = LocalMediaStore.loadPhotos(named: files)
        } else {
            photoDataList = try c.decodeIfPresent([Data].self, forKey: .photoDataList) ?? []
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(trade, forKey: .trade)
        try c.encode(severity, forKey: .severity)
        try c.encode(location, forKey: .location)
        try c.encode(recommendedAction, forKey: .recommendedAction)
        try c.encode(notes, forKey: .notes)
        try c.encode(assignee, forKey: .assignee)
        try c.encode(status, forKey: .status)
        try c.encode(rawVoiceTranscript, forKey: .rawVoiceTranscript)
        try c.encode(inferenceSource, forKey: .inferenceSource)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(LocalMediaStore.savePhotos(photoDataList), forKey: .photoFiles)
    }
}
