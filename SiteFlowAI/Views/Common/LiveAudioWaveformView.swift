import SwiftUI

public struct LiveAudioWaveformView: View {
    public let isRecording: Bool
    public var accentColor: Color = Color.safetyAmber
    
    @State private var barHeights: [CGFloat] = [12, 24, 40, 60, 30, 75, 45, 80, 50, 65, 35, 20]
    @State private var timer: Timer? = nil
    
    public init(isRecording: Bool, accentColor: Color = Color.safetyAmber) {
        self.isRecording = isRecording
        self.accentColor = accentColor
    }
    
    public var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<barHeights.count, id: \.self) { idx in
                RoundedRectangle(cornerRadius: 3)
                    .fill(
                        LinearGradient(
                            colors: isRecording
                                ? [accentColor.opacity(0.6), accentColor]
                                : [Color.gray.opacity(0.3), Color.gray.opacity(0.15)],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                    )
                    .frame(width: 4, height: isRecording ? barHeights[idx] : 6)
                    .animation(
                        isRecording
                            ? Animation.easeInOut(duration: 0.18 + Double(idx % 4) * 0.05).repeatForever(autoreverses: true)
                            : .default,
                        value: barHeights[idx]
                    )
            }
        }
        .frame(height: 50)
        .onAppear {
            if isRecording {
                startWaveAnimation()
            }
        }
        .onChange(of: isRecording) { _, recording in
            if recording {
                startWaveAnimation()
            } else {
                stopWaveAnimation()
            }
        }
        .onDisappear {
            stopWaveAnimation()
        }
    }
    
    private func startWaveAnimation() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.16, repeats: true) { _ in
            withAnimation {
                barHeights = (0..<12).map { _ in
                    CGFloat.random(in: 10...50)
                }
            }
        }
    }
    
    private func stopWaveAnimation() {
        timer?.invalidate()
        timer = nil
        withAnimation {
            barHeights = (0..<12).map { _ in 6 }
        }
    }
}

public struct ModelEngineBadge: View {
    public let isLocal: Bool
    public let latencyMs: Double
    public var showDetails: Bool = true
    
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @State private var showingInfoSheet: Bool = false
    
    public init(isLocal: Bool = true, latencyMs: Double = 18.0, showDetails: Bool = true) {
        self.isLocal = isLocal
        self.latencyMs = latencyMs
        self.showDetails = showDetails
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        Button(action: {
            showingInfoSheet = true
        }) {
            HStack(spacing: 6) {
                // Pulse dot
                Circle()
                    .fill(isLocal ? Color.statusGreen : Color.statusBlue)
                    .frame(width: 7, height: 7)
                    .shadow(color: (isLocal ? Color.statusGreen : Color.statusBlue).opacity(0.6), radius: 3)
                
                Image(systemName: isLocal ? "cpu.fill" : "cloud.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isLocal ? Color.statusGreen : Color.statusBlue)
                
                Text(isLocal ? "Apple Foundation Models · On-Device" : "Firebase AI Logic · Cloud Gemini")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundColor(isDark ? Color.white : Color.primaryNavy)
                
                if showDetails {
                    Text("(\(Int(latencyMs))ms)")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    
                    Image(systemName: "info.circle")
                        .font(.system(size: 10))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.7))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isLocal ? Color.statusGreen.opacity(isDark ? 0.22 : 0.10) : Color.statusBlue.opacity(isDark ? 0.22 : 0.10))
            )
            .overlay(
                Capsule()
                    .stroke(
                        isLocal ? Color.statusGreen.opacity(0.35) : Color.statusBlue.opacity(0.35),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showingInfoSheet) {
            ModelTransparencySheet(isLocal: isLocal, latencyMs: latencyMs)
        }
    }
}

public struct ModelTransparencySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public let isLocal: Bool
    public let latencyMs: Double
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        NavigationView {
            ZStack {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                VStack(alignment: .leading, spacing: 20) {
                    // Header card
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(isLocal ? Color.statusGreen.opacity(0.18) : Color.statusBlue.opacity(0.18))
                                .frame(width: 54, height: 54)
                            Image(systemName: isLocal ? "cpu.fill" : "cloud.fill")
                                .font(.system(size: 26))
                                .foregroundColor(isLocal ? Color.statusGreen : Color.statusBlue)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(isLocal ? "On-Device Neural Engine" : "Cloud Gemini Inference")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            Text(isLocal ? "Apple Foundation Models Core" : "Google Cloud Gemini 2.0 Flash")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.adaptiveCard(isDark: isDark))
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                    )
                    
                    // Technical Telemetry
                    VStack(alignment: .leading, spacing: 12) {
                        Text("TELEMETRY & PRIVACY METRICS")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        telemetryRow(label: "Inference Latency", value: "\(Int(latencyMs)) ms", isDark: isDark)
                        telemetryRow(label: "Hardware Acceleration", value: "Apple Silicon Neural Engine", isDark: isDark)
                        telemetryRow(label: "Data Egress / Transmission", value: isLocal ? "0 KB (100% Local / Private)" : "Encrypted SSL / Firebase", isDark: isDark)
                        telemetryRow(label: "Model Temperature", value: "0.2 (High Precision)", isDark: isDark)
                        telemetryRow(label: "Cost Per Extraction", value: "$0.00 (Zero API Cost)", isDark: isDark)
                        telemetryRow(label: "Cloud Fallback Engine", value: "Firebase AI Logic (Gemini 2.0)", isDark: isDark)
                    }
                    .padding(16)
                    .background(Color.adaptiveCard(isDark: isDark))
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                    )
                    
                    // Hackathon Statement
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "sparkles")
                            .foregroundColor(Color.safetyAmber)
                        Text("Engineered for the Google Firebase #BuildHybridAI 2026 Hackathon using Firebase AI Logic. High-volume defect logging runs locally on Apple Silicon for instant field response, automatically falling back to Cloud Gemini when cross-correlating multi-room structural reports.")
                            .font(.system(size: 12))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(Color.safetyAmber.opacity(0.08))
                    .cornerRadius(12)
                    
                    Spacer()
                }
                .padding(20)
            }
            .navigationBarTitle("AI Engine Telemetry", displayMode: .inline)
            .navigationBarItems(trailing: Button("Done") { dismiss() }.foregroundColor(Color.safetyAmber))
        }
    }
    
    private func telemetryRow(label: String, value: String, isDark: Bool) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
        }
        .padding(.vertical, 2)
    }
}
