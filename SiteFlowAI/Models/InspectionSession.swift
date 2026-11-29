import Foundation

public enum ClipProcessingStatus: String, Codable, Hashable {
    case recorded = "Ready"
    case pendingSync = "Queued Offline"
    case processing = "Processing..."
    case processed = "Processed"
    case failed = "Retry Needed"
}

public struct TimestampedPhoto: Identifiable, Codable, Hashable {
    public var id: String
    public var timestampSeconds: Double
    public var imageData: Data
    
    public init(id: String = UUID().uuidString, timestampSeconds: Double, imageData: Data) {
        self.id = id
        self.timestampSeconds = timestampSeconds
        self.imageData = imageData
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, timestampSeconds, imageFile, imageData
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        timestampSeconds = try c.decode(Double.self, forKey: .timestampSeconds)
        if let file = try c.decodeIfPresent(String.self, forKey: .imageFile),
           let loaded = LocalMediaStore.loadPhoto(named: file) {
            imageData = loaded
        } else {
            imageData = try c.decodeIfPresent(Data.self, forKey: .imageData) ?? Data()
        }
    }
    
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(timestampSeconds, forKey: .timestampSeconds)
        if let file = LocalMediaStore.savePhoto(imageData) {
            try c.encode(file, forKey: .imageFile)
        }
    }
}

public struct AudioWalkthroughClip: Identifiable, Codable, Hashable {
    public var id: String
    public var title: String
    public var audioFileName: String
    public var durationSeconds: Double
    public var createdAt: Date
    public var photos: [TimestampedPhoto]
    public var status: ClipProcessingStatus
    public var generatedIssueCount: Int
    public var errorMessage: String?
    
    public init(
        id: String = UUID().uuidString,
        title: String,
        audioFileName: String,
        durationSeconds: Double,
        createdAt: Date = Date(),
        photos: [TimestampedPhoto] = [],
        status: ClipProcessingStatus = .recorded,
        generatedIssueCount: Int = 0,
        errorMessage: String? = nil
    ) {
        self.id = id
        self.title = title
        self.audioFileName = audioFileName
        self.durationSeconds = durationSeconds
        self.createdAt = createdAt
        self.photos = photos
        self.status = status
        self.generatedIssueCount = generatedIssueCount
        self.errorMessage = errorMessage
    }
}

public enum SessionStatus: String, Codable, CaseIterable {
    case inProgress = "In Progress"
    case completed = "Completed"
}

public struct InspectionSession: Identifiable, Codable, Hashable {
    public var id: String
    public var title: String
    public var siteLocation: String
    public var coverImageData: Data?
    public var auditDate: Date
    public var detailsNotes: String
    public var auditorCompany: String
    public var auditorName: String
    public var auditorSignatureData: Data?
    public var status: SessionStatus
    public var defects: [DefectItem]
    public var walkthroughClips: [AudioWalkthroughClip]
    public var createdAt: Date
    
    public init(
        id: String = UUID().uuidString,
        title: String,
        siteLocation: String = "",
        coverImageData: Data? = nil,
        auditDate: Date = Date(),
        detailsNotes: String = "",
        auditorCompany: String = "",
        auditorName: String = "Lead Superintendent",
        auditorSignatureData: Data? = nil,
        status: SessionStatus = .inProgress,
        defects: [DefectItem] = [],
        walkthroughClips: [AudioWalkthroughClip] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.siteLocation = siteLocation
        self.coverImageData = coverImageData
        self.auditDate = auditDate
        self.detailsNotes = detailsNotes
        self.auditorCompany = auditorCompany
        self.auditorName = auditorName
        self.auditorSignatureData = auditorSignatureData
        self.status = status
        self.defects = defects
        self.walkthroughClips = walkthroughClips
        self.createdAt = createdAt
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, title, siteLocation, coverImageFile, coverImageData, auditDate, detailsNotes
        case auditorCompany, auditorName, auditorSignatureFile, auditorSignatureData
        case status, defects, walkthroughClips, createdAt
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        siteLocation = try c.decodeIfPresent(String.self, forKey: .siteLocation) ?? ""
        if let coverFile = try c.decodeIfPresent(String.self, forKey: .coverImageFile) {
            coverImageData = LocalMediaStore.loadPhoto(named: coverFile)
        } else {
            coverImageData = try c.decodeIfPresent(Data.self, forKey: .coverImageData)
        }
        auditDate = try c.decodeIfPresent(Date.self, forKey: .auditDate) ?? Date()
        detailsNotes = try c.decodeIfPresent(String.self, forKey: .detailsNotes) ?? ""
        auditorCompany = try c.decodeIfPresent(String.self, forKey: .auditorCompany) ?? ""
        auditorName = try c.decodeIfPresent(String.self, forKey: .auditorName) ?? "Lead Superintendent"
        if let sigFile = try c.decodeIfPresent(String.self, forKey: .auditorSignatureFile) {
            auditorSignatureData = LocalMediaStore.loadPhoto(named: sigFile)
        } else {
            auditorSignatureData = try c.decodeIfPresent(Data.self, forKey: .auditorSignatureData)
        }
        status = try c.decodeIfPresent(SessionStatus.self, forKey: .status) ?? .inProgress
        defects = try c.decodeIfPresent([DefectItem].self, forKey: .defects) ?? []
        walkthroughClips = try c.decodeIfPresent([AudioWalkthroughClip].self, forKey: .walkthroughClips) ?? []
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
    
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(siteLocation, forKey: .siteLocation)
        if let cover = coverImageData, let file = LocalMediaStore.savePhoto(cover) {
            try c.encode(file, forKey: .coverImageFile)
        }
        try c.encode(auditDate, forKey: .auditDate)
        try c.encode(detailsNotes, forKey: .detailsNotes)
        try c.encode(auditorCompany, forKey: .auditorCompany)
        try c.encode(auditorName, forKey: .auditorName)
        if let sig = auditorSignatureData, let file = LocalMediaStore.savePhoto(sig) {
            try c.encode(file, forKey: .auditorSignatureFile)
        }
        try c.encode(status, forKey: .status)
        try c.encode(defects, forKey: .defects)
        try c.encode(walkthroughClips, forKey: .walkthroughClips)
        try c.encode(createdAt, forKey: .createdAt)
    }
    
    // Quick Computed Stats
    public var totalCount: Int {
        defects.count
    }
    
    public var openCount: Int {
        defects.filter { $0.status == .open }.count
    }
    
    public var inProgressCount: Int {
        defects.filter { $0.status == .inProgress }.count
    }
    
    public var resolvedCount: Int {
        defects.filter { $0.status == .resolved }.count
    }
    
    public var criticalCount: Int {
        defects.filter { $0.severity == .critical && $0.status != .resolved }.count
    }
    
    public var highCount: Int {
        defects.filter { $0.severity == .high && $0.status != .resolved }.count
    }
    
    public var totalPhotoCount: Int {
        defects.reduce(0) { $0 + $1.photoDataList.count } + (coverImageData != nil ? 1 : 0)
    }
}

public struct MasterAuditReport: Identifiable, Codable {
    public var id: String = UUID().uuidString
    public var sessionId: String
    public var generatedAt: Date = Date()
    public var executiveSummary: String
    public var rootCauseAnalysis: String
    public var tradeActionItems: [String]
    public var safetyComplianceNotes: String
    public var tokensProcessed: Int
    public var processingTimeSeconds: Double
    
    public init(
        id: String = UUID().uuidString,
        sessionId: String,
        generatedAt: Date = Date(),
        executiveSummary: String,
        rootCauseAnalysis: String,
        tradeActionItems: [String],
        safetyComplianceNotes: String,
        tokensProcessed: Int = 0,
        processingTimeSeconds: Double = 0.0
    ) {
        self.id = id
        self.sessionId = sessionId
        self.generatedAt = generatedAt
        self.executiveSummary = executiveSummary
        self.rootCauseAnalysis = rootCauseAnalysis
        self.tradeActionItems = tradeActionItems
        self.safetyComplianceNotes = safetyComplianceNotes
        self.tokensProcessed = tokensProcessed
        self.processingTimeSeconds = processingTimeSeconds
    }
}
