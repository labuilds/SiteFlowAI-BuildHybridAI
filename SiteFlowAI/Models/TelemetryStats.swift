import Foundation

public struct TelemetryStats: Codable {
    public var onDeviceCount: Int = 0
    public var cloudCount: Int = 0
    public var totalCostSavedUSD: Double = 0.0
    public var totalLatencyOnDeviceMs: Double = 0.0
    public var totalLatencyCloudMs: Double = 0.0
    
    public var averageOnDeviceLatencyMs: Double {
        onDeviceCount > 0 ? (totalLatencyOnDeviceMs / Double(onDeviceCount)) : 22.0
    }
    
    public var averageCloudLatencyMs: Double {
        cloudCount > 0 ? (totalLatencyCloudMs / Double(cloudCount)) : 1650.0
    }
    
    public var onDevicePercentage: Double {
        let total = onDeviceCount + cloudCount
        guard total > 0 else { return 100.0 }
        return (Double(onDeviceCount) / Double(total)) * 100.0
    }
    
    public mutating func recordInference(source: InferenceSource, latencyMs: Double) {
        switch source {
        case .onDevice:
            onDeviceCount += 1
            totalLatencyOnDeviceMs += latencyMs
            totalCostSavedUSD += 0.035 // Estimated average savings vs GPT-4o / cloud vision call
        case .cloudFallback, .cloudSynthesis:
            cloudCount += 1
            totalLatencyCloudMs += latencyMs
        case .pendingCloudSync:
            break
        }
    }
}
