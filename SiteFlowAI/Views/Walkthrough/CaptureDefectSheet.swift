import SwiftUI

public struct CaptureDefectSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject var speechService = SpeechRecognitionService.shared
    @ObservedObject var aiManager = HybridAIManager.shared
    @ObservedObject var syncService = FirestoreSyncService.shared
    
    @State private var locationInput: String = "Sub-Basement B1"
    @State private var isProcessing: Bool = false
    
    public init() {}
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        NavigationView {
            ZStack {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // 0. Hybrid Routing Telemetry HUD
                        HStack(spacing: 8) {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(aiManager.isOnDeviceAvailable ? Color.verdeCorse : Color.modenaAmber)
                                    .frame(width: 6, height: 6)
                                    .shadow(color: (aiManager.isOnDeviceAvailable ? Color.verdeCorse : Color.modenaAmber).opacity(0.8), radius: 3)
                                Text(aiManager.isOnDeviceAvailable ? "HYBRID: AFM ON-DEVICE" : "HYBRID: GEMINI 3.5")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    .tracking(0.6)
                            }
                            
                            Spacer()
                            
                            HStack(spacing: 4) {
                                Text("PRIMARY: AFM")
                                    .font(.system(size: 8, weight: .black, design: .monospaced))
                                    .foregroundColor(aiManager.isOnDeviceAvailable ? Color.verdeCorse : Color.adaptiveTextSecondary(isDark: isDark))
                                Text("•")
                                    .font(.system(size: 8))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                Text("FALLBACK: GEMINI")
                                    .font(.system(size: 8, weight: .black, design: .monospaced))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                            .cornerRadius(4)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glassCard(cornerRadius: 10)
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        
                        // 1. Microphone Radar Controller
                        ZStack {
                            CanvasRadarView(isRecording: speechService.isRecording)
                            
                            Button(action: toggleRecording) {
                                ZStack {
                                    // Machined Outer Bevel Ring
                                    Circle()
                                        .stroke(
                                            LinearGradient(
                                                colors: isDark ? [Color.white.opacity(0.35), Color.white.opacity(0.08)] : [Color.black.opacity(0.12), Color.black.opacity(0.04)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1.5
                                        )
                                        .frame(width: 82, height: 82)
                                    
                                    // Rosso Corsa Engine Ignition Core
                                    Circle()
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 1.0, green: 0.16, blue: 0.26),
                                                    Color(red: 0.82, green: 0.04, blue: 0.14)
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .frame(width: 74, height: 74)
                                        .shadow(
                                            color: primaryRed.opacity(speechService.isRecording ? 0.75 : 0.4),
                                            radius: speechService.isRecording ? 20 : 10,
                                            y: 4
                                        )
                                    
                                    Image(systemName: speechService.isRecording ? "stop.fill" : "mic.fill")
                                        .font(.system(size: 26, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .frame(height: 140)
                        .padding(.top, 10)
                        
                        // Status text
                        Text(speechService.isRecording ? "LISTENING..." : "TAP MIC TO SPEAK OR TYPE NOTE")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(speechService.isRecording ? primaryRed : Color.adaptiveTextSecondary(isDark: isDark))
                            .tracking(0.8)
                        
                        // Error Notice (if any)
                        if let error = speechService.errorMessage {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color.modenaAmber)
                                Text(error)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundColor(Color.modenaAmber)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.modenaAmber.opacity(0.12))
                            .cornerRadius(8)
                            .padding(.horizontal, 20)
                        }
                        
                        // 2. Interactive Real-Time / Editable Transcript Console
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                HStack(spacing: 5) {
                                    Image(systemName: "waveform")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(primaryRed)
                                    Text("SNAG OBSERVATION")
                                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                        .foregroundColor(primaryRed)
                                        .tracking(0.6)
                                }
                                
                                Spacer()
                                
                                if speechService.isRecording {
                                    Text("LIVE")
                                        .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(primaryRed)
                                        .cornerRadius(4)
                                } else if !speechService.transcript.isEmpty {
                                    Button("Clear") {
                                        speechService.transcript = ""
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                }
                            }
                            
                            TextField("Describe defect or tap quick presets below...", text: $speechService.transcript, axis: .vertical)
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                .lineLimit(3...5)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 14)
                        .padding(.horizontal, 20)
                        
                        // 3. Quick Scenario Presets
                        VStack(alignment: .leading, spacing: 8) {
                            Text("QUICK PRESETS")
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                .tracking(0.8)
                                .padding(.horizontal, 22)
                            
                            VStack(spacing: 8) {
                                HStack(spacing: 8) {
                                    sampleChip(
                                        title: "⚡ Exposed Wire",
                                        note: "Exposed Romex conductors near metal stud without bushing.",
                                        zone: "Sub-Basement B1"
                                    )
                                    sampleChip(
                                        title: "💧 Pipe Leak",
                                        note: "Uninsulated cold water line condensation dripping on conduit.",
                                        zone: "Mechanical Chase L2"
                                    )
                                }
                                HStack(spacing: 8) {
                                    sampleChip(
                                        title: "🧱 Shear Crack",
                                        note: "Diagonal structural crack on basement foundation column.",
                                        zone: "Basement Column B4"
                                    )
                                    sampleChip(
                                        title: "🧯 Missing Rail",
                                        note: "Stairwell opening missing OSHA compliant guardrail.",
                                        zone: "Stairwell Core 3"
                                    )
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        // 4. Zone Location
                        VStack(alignment: .leading, spacing: 6) {
                            Text("LOCATION")
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                .tracking(0.8)
                                .padding(.horizontal, 22)
                            
                            HStack(spacing: 10) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(primaryRed)
                                TextField("e.g. Basement B1, Level 2", text: $locationInput)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            }
                            .padding(12)
                            .glassCard(cornerRadius: 12)
                            .padding(.horizontal, 20)
                        }
                        
                        // 5. Primary Save Button
                        VStack(spacing: 6) {
                            Button(action: saveDefect) {
                                HStack(spacing: 8) {
                                    if isProcessing {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        Text("HYBRID INFERENCE...")
                                            .font(.system(size: 13, weight: .bold))
                                    } else {
                                        Image(systemName: "bolt.fill")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("ANALYZE & LOG DEFECT")
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(
                                                speechService.transcript.isEmpty
                                                    ? (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                                                    : primaryRed
                                            )
                                        
                                        if !speechService.transcript.isEmpty {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(
                                                    LinearGradient(
                                                        colors: [Color.white.opacity(0.4), Color.clear],
                                                        startPoint: .top,
                                                        endPoint: .bottom
                                                    ),
                                                    lineWidth: 0.8
                                                )
                                        }
                                    }
                                    .shadow(
                                        color: speechService.transcript.isEmpty ? Color.clear : primaryRed.opacity(isDark ? 0.55 : 0.35),
                                        radius: 14,
                                        y: 4
                                    )
                                )
                            }
                            .disabled(speechService.transcript.isEmpty || isProcessing)
                            
                            // Engine attribution footer
                            HStack(spacing: 4) {
                                Image(systemName: "cpu")
                                    .font(.system(size: 9))
                                Text("Powered by Firebase AI Logic HybridModel (AFM + Gemini 3.5)")
                                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            }
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .padding(.top, 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                    }
                }
            }
            .navigationTitle("Dictate Snag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        speechService.stopRecording()
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                }
            }
        }
    }
    
    private func toggleRecording() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if speechService.isRecording {
            speechService.stopRecording()
        } else {
            speechService.startRecording()
        }
    }
    
    private func sampleChip(title: String, note: String, zone: String) -> some View {
        let isDark = themeManager.isDark
        
        return Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            speechService.simulateVoiceInput(sample: note)
            locationInput = zone
        }) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .glassCard(cornerRadius: 10)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func saveDefect() {
        guard !speechService.transcript.isEmpty else { return }
        isProcessing = true
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        
        Task {
            let extracted = await aiManager.extractDefect(
                voiceTranscript: speechService.transcript,
                imageData: nil,
                locationHint: locationInput
            )
            
            let newDefect = DefectItem(
                title: extracted.title,
                trade: extracted.trade,
                severity: extracted.severity,
                location: extracted.location,
                recommendedAction: extracted.recommendedAction,
                notes: speechService.transcript,
                assignee: extracted.assignee.isEmpty ? "Unassigned" : extracted.assignee,
                status: .open,
                rawVoiceTranscript: speechService.transcript,
                inferenceSource: extracted.source,
                createdAt: Date(),
                photoDataList: []
            )
            
            syncService.addDefectToActiveSession(newDefect)
            speechService.stopRecording()
            speechService.transcript = ""
            isProcessing = false
            dismiss()
        }
    }
}
