import SwiftUI
import UIKit

public struct ProjectIssuesTab: View {
    @Binding public var session: InspectionSession
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var speechService = SpeechRecognitionService.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    
    // Sheets & Modals
    @State private var showingAddIssueSheet: Bool = false
    @State private var editingDefect: DefectItem? = nil
    @State private var isVoiceListening: Bool = false
    @State private var voiceBannerText: String = ""
    @State private var showingVoiceModal: Bool = false
    @State private var showingWalkthroughVault: Bool = false
    @State private var showingCaptureMenu: Bool = false
    
    public init(session: Binding<InspectionSession>) {
        self._session = session
    }
    
    // Grouping
    private var openDefects: [DefectItem] {
        session.defects.filter { $0.status == .open }
    }
    
    private var inProgressDefects: [DefectItem] {
        session.defects.filter { $0.status == .inProgress }
    }
    
    private var resolvedDefects: [DefectItem] {
        session.defects.filter { $0.status == .resolved }
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        let isEmptyProject = session.defects.isEmpty && session.walkthroughClips.isEmpty
        let pendingWalkCount = session.walkthroughClips.filter { $0.status == .recorded || $0.status == .pendingSync }.count
        
        ZStack(alignment: .bottomTrailing) {
            List {
                // 1. Open Issues Section
                if !openDefects.isEmpty {
                Section(header: sectionHeader("Open (\(openDefects.count))", color: Color.adaptiveTextPrimary(isDark: isDark))) {
                    ForEach(openDefects) { defect in
                        issueRow(defect: defect, isDark: isDark)
                    }
                }
            }
            
            // 3. In Progress Section
            if !inProgressDefects.isEmpty {
                Section(header: sectionHeader("In Progress (\(inProgressDefects.count))", color: Color.statusBlue)) {
                    ForEach(inProgressDefects) { defect in
                        issueRow(defect: defect, isDark: isDark)
                    }
                }
            }
            
            // 4. Resolved Section
            if !resolvedDefects.isEmpty {
                Section(header: sectionHeader("Resolved (\(resolvedDefects.count))", color: Color.statusGreen)) {
                    ForEach(resolvedDefects) { defect in
                        issueRow(defect: defect, isDark: isDark)
                    }
                }
            }
            
            // Empty State
            if session.defects.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "checklist")
                        .font(.system(size: 48))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.5))
                    
                    Text("No Issues Yet")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    Text("Record a walkthrough or log your first issue.")
                        .font(.system(size: 14))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            
            Color.clear
                .frame(height: 100)
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.adaptiveCanvas(isDark: isDark))
            
            // Empty-state plain prompt + curvy arrow pointing to Mic FAB
            if isEmptyProject && !showingCaptureMenu {
                VStack(alignment: .trailing, spacing: 6) {
                    Text("Tap the mic to start logging")
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        .padding(.trailing, 4)
                    
                    CurvyPointerArrow()
                        .stroke(
                            Color.safetyAmber.opacity(0.85),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                        )
                        .frame(width: 72, height: 64)
                        .padding(.trailing, 26)
                }
                .padding(.trailing, 24)
                .padding(.bottom, 86)
                .allowsHitTesting(false)
                .transition(.opacity)
            }
            
            // Dimmed backdrop when capture menu is open
            if showingCaptureMenu {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            showingCaptureMenu = false
                        }
                    }
            }
            
            // Bottom-Right Floating Capture Menu + Liquid Glass Mic FAB
            VStack(alignment: .trailing, spacing: 12) {
                if showingCaptureMenu {
                    VStack(alignment: .trailing, spacing: 10) {
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            showingCaptureMenu = false
                            showingWalkthroughVault = true
                        }) {
                            HStack(spacing: 12) {
                                VStack(alignment: .trailing, spacing: 2) {
                                    HStack(spacing: 6) {
                                        if pendingWalkCount > 0 {
                                            Text("\(pendingWalkCount)")
                                                .font(.system(size: 11, weight: .bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.safetyAmber)
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                        }
                                        Text("Walk & Record")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    }
                                    Text("Record & snap photos, sort later")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                }
                                Image(systemName: "waveform.badge.plus")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 42, height: 42)
                                    .nativeGlassTintedCircle(color: Color.primaryNavy)
                            }
                            .padding(.leading, 16)
                            .padding(.trailing, 8)
                            .padding(.vertical, 8)
                            .nativeGlassRounded(cornerRadius: 28, isDark: isDark, interactive: true)
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            showingCaptureMenu = false
                            editingDefect = nil
                            showingAddIssueSheet = true
                        }) {
                            HStack(spacing: 12) {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("Log One Issue")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    Text("Voice, photo, or manual entry")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                }
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 42, height: 42)
                                    .nativeGlassTintedCircle(color: Color.safetyAmber)
                            }
                            .padding(.leading, 16)
                            .padding(.trailing, 8)
                            .padding(.vertical, 8)
                            .nativeGlassRounded(cornerRadius: 28, isDark: isDark, interactive: true)
                        }
                        .buttonStyle(.plain)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                        showingCaptureMenu.toggle()
                    }
                }) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: showingCaptureMenu ? "xmark" : "mic.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 58, height: 58)
                            .nativeGlassTintedCircle(color: showingCaptureMenu ? Color.primaryNavy : Color.safetyAmber)
                        
                        if pendingWalkCount > 0 && !showingCaptureMenu {
                            Circle()
                                .fill(Color.primaryNavy)
                                .frame(width: 14, height: 14)
                                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                                .offset(x: 2, y: -2)
                        }
                    }
                }
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
        .navigationDestination(isPresented: $showingAddIssueSheet) {
            IssueDetailView(defect: editingDefect) { savedDefect in
                if let idx = session.defects.firstIndex(where: { $0.id == savedDefect.id }) {
                    session.defects[idx] = savedDefect
                } else {
                    session.defects.insert(savedDefect, at: 0)
                }
            }
        }
        .navigationDestination(isPresented: $showingWalkthroughVault) {
            WalkthroughRecordingsView(session: $session)
        }
        .sheet(isPresented: $showingVoiceModal) {
            VoiceSnagCaptureSheet(
                locationHint: "",
                onCaptured: { newDefect in
                    session.defects.insert(newDefect, at: 0)
                    showingVoiceModal = false
                },
                onCapturedBatch: { newDefects in
                    for d in newDefects.reversed() {
                        session.defects.insert(d, at: 0)
                    }
                    showingVoiceModal = false
                }
            )
        }
        .onAppear {
            syncPendingWork()
        }
        .onChange(of: aiManager.isNetworkAvailable) { _, isOnline in
            if isOnline {
                syncPendingWork()
            }
        }
    }
    
    private func syncPendingWork() {
        Task {
            let synced = await aiManager.syncPendingDefects(defects: session.defects)
            await MainActor.run {
                session.defects = synced
            }
            await WalkthroughClipProcessor.syncPendingClips(in: $session)
        }
    }
    
    // MARK: - Section Header & Swipeable Row
    private func sectionHeader(_ title: String, color: Color) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(color)
            .textCase(nil)
    }
    
    @ViewBuilder
    private func issueRow(defect: DefectItem, isDark: Bool) -> some View {
        issueCard(defect: defect, isDark: isDark)
            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    session.defects.removeAll(where: { $0.id == defect.id })
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    if let idx = session.defects.firstIndex(where: { $0.id == defect.id }) {
                        session.defects[idx].status = (defect.status == .resolved) ? .open : .resolved
                    }
                } label: {
                    Label(defect.status == .resolved ? "Reopen" : "Resolve", systemImage: defect.status == .resolved ? "arrow.uturn.backward" : "checkmark")
                }
                .tint(defect.status == .resolved ? Color.safetyAmber : Color.statusGreen)
            }
    }
    
    // MARK: - Issue Card
    @ViewBuilder
    private func issueCard(defect: DefectItem, isDark: Bool) -> some View {
        Button(action: {
            editingDefect = defect
            showingAddIssueSheet = true
        }) {
            HStack(spacing: 12) {
                // Leading Icon / Thumbnail
                if let firstPhotoData = defect.photoDataList.first, let uiImg = UIImage(data: firstPhotoData) {
                    Image(uiImage: uiImg)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(red: 0.94, green: 0.95, blue: 0.97))
                            .frame(width: 46, height: 46)
                        
                        Image(systemName: defect.status == .resolved ? "checkmark.circle.fill" : "exclamationmark.triangle")
                            .font(.system(size: 20))
                            .foregroundColor(defect.status == .resolved ? Color.statusGreen : Color.adaptiveTextSecondary(isDark: isDark))
                    }
                }
                
                // Title & Details
                VStack(alignment: .leading, spacing: 4) {
                    Text(defect.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .fixedSize(horizontal: false, vertical: true)
                    
                    HStack(spacing: 6) {
                        Text(defect.assignee.isEmpty ? "Unassigned" : defect.assignee)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .lineLimit(1)
                            .truncationMode(.tail)
                        
                        Text("•")
                            .font(.system(size: 11))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                        
                        Text("\(defect.photoDataList.count) \(defect.photoDataList.count == 1 ? "Photo" : "Photos")")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                
                Spacer(minLength: 8)
                
                // Priority Pill
                Text(defect.severity.rawValue)
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(defect.severity.color)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                    .fixedSize(horizontal: true, vertical: false)
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
            }
            .padding(14)
            .nativeGlassRounded(cornerRadius: 12, isDark: isDark)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button(defect.status == .resolved ? "Mark as Open" : "Mark as Resolved") {
                if let idx = session.defects.firstIndex(where: { $0.id == defect.id }) {
                    session.defects[idx].status = (defect.status == .resolved) ? .open : .resolved
                }
            }
            
            Button("Delete Issue", role: .destructive) {
                session.defects.removeAll(where: { $0.id == defect.id })
            }
        }
    }
}

// MARK: - Voice Snag Dedicated Fast Capture Sheet (Full Transcript + Review Before Logging)
public struct VoiceSnagCaptureSheet: View {
    public let locationHint: String
    public var onCaptured: (DefectItem) -> Void
    public var onCapturedBatch: (([DefectItem]) -> Void)?
    
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var speechService = SpeechRecognitionService.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    
    @State private var isWalkthroughMode: Bool = false
    @State private var isAnalyzing: Bool = false
    @State private var isLogging: Bool = false
    @State private var userEditedTranscript: String = ""
    @State private var parsedPreview: DefectExtractionOutput? = nil
    @State private var parsedBatch: [DefectExtractionOutput] = []
    @State private var selectedDetent: PresentationDetent = .medium
    
    public init(
        locationHint: String,
        onCaptured: @escaping (DefectItem) -> Void,
        onCapturedBatch: (([DefectItem]) -> Void)? = nil
    ) {
        self.locationHint = locationHint
        self.onCaptured = onCaptured
        self.onCapturedBatch = onCapturedBatch
    }
    
    private var activeTranscript: String {
        if speechService.isRecording {
            return speechService.transcript
        } else if !userEditedTranscript.isEmpty {
            return userEditedTranscript
        } else {
            return speechService.transcript
        }
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        let isRecording = speechService.isRecording
        
        ZStack {
            Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // 1. Honest Top Status Bar
                HStack {
                    statusPill(isRecording: isRecording, isDark: isDark)
                    
                    Spacer()
                    
                    Button(action: {
                        if isRecording {
                            speechService.stopRecording()
                        }
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 12)
                
                // 1.5 Mode Switcher (One Issue vs. Multiple Issues)
                VStack(spacing: 6) {
                    Picker("Capture Mode", selection: $isWalkthroughMode) {
                        Text("One Issue").tag(false)
                        Text("Multiple Issues").tag(true)
                    }
                    .pickerStyle(.segmented)
                    
                    Text(isWalkthroughMode
                         ? "Cloud AI · Keep talking across rooms — AI splits them"
                         : "On-Device AI · Speak one defect (works offline)")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
                .onChange(of: isWalkthroughMode) { _, _ in
                    if !isRecording && !activeTranscript.isEmpty {
                        analyzeCurrentTranscript()
                    }
                }
                
                // 2. Main Scrollable Content (Transcript + Review Card)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        // Compact Waveform Header
                        HStack(spacing: 5) {
                            ForEach(0..<9, id: \.self) { i in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(isRecording ? Color.safetyAmber : Color.adaptiveTextSecondary(isDark: isDark).opacity(0.25))
                                    .frame(width: 3.5, height: isRecording ? CGFloat([12, 24, 34, 18, 40, 26, 36, 16, 10][i]) : 4)
                                    .animation(
                                        isRecording ? Animation.easeInOut(duration: 0.25 + Double(i % 3) * 0.1).repeatForever(autoreverses: true) : .default,
                                        value: isRecording
                                    )
                            }
                        }
                        .frame(height: 44)
                        .padding(.top, 4)
                        
                        // Full, Never-Truncated Transcript (Live Scrollable -> Editable Review)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Text(isRecording ? "Live Transcript" : "Recorded Note")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                if !isRecording && !activeTranscript.isEmpty {
                                    Text("• Tap to edit")
                                        .font(.system(size: 11))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.75))
                                }
                                Spacer()
                                if !isRecording && !activeTranscript.isEmpty {
                                    Button("Re-analyze") {
                                        hideKeyboard()
                                        analyzeCurrentTranscript()
                                    }
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(Color.safetyAmber)
                                }
                            }
                            
                            if isRecording {
                                ScrollViewReader { proxy in
                                    ScrollView {
                                        Text(activeTranscript.isEmpty
                                             ? (isWalkthroughMode
                                                ? "Walk through rooms and speak each defect — AI will split them automatically..."
                                                : "Describe one issue (e.g. 'Leaking pipe in Room 204, assign to Keshav')...")
                                             : activeTranscript)
                                            .font(.system(size: 17, weight: .medium))
                                            .foregroundColor(activeTranscript.isEmpty ? Color.adaptiveTextSecondary(isDark: isDark).opacity(0.5) : Color.adaptiveTextPrimary(isDark: isDark))
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .lineSpacing(4)
                                            .id("transcriptBottom")
                                    }
                                    .frame(minHeight: 110, maxHeight: 180)
                                    .onChange(of: activeTranscript) { _, newValue in
                                        withAnimation {
                                            proxy.scrollTo("transcriptBottom", anchor: .bottom)
                                        }
                                        if newValue.count > 70 && selectedDetent != .large {
                                            selectedDetent = .large
                                        }
                                    }
                                }
                                .padding(12)
                                .background(Color.adaptiveCard(isDark: isDark))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.safetyAmber.opacity(0.4), lineWidth: 1)
                                )
                            } else {
                                TextEditor(text: $userEditedTranscript)
                                    .font(.system(size: 15.5, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 120, maxHeight: 210)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(Color.adaptiveCard(isDark: isDark))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                                    )
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // 3. AI Review Card (Full Fields, Zero Truncation)
                        if isAnalyzing {
                            HStack(spacing: 10) {
                                ProgressView().tint(Color.safetyAmber)
                                Text("Extracting defect details...")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .background(Color.adaptiveCard(isDark: isDark))
                            .cornerRadius(12)
                            .padding(.horizontal, 20)
                        } else if isWalkthroughMode && !parsedBatch.isEmpty && !activeTranscript.isEmpty && !isRecording {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text("\(parsedBatch.count) \(parsedBatch.count == 1 ? "Issue" : "Issues") Found")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    Spacer()
                                    Text("GEMINI CLOUD")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundColor(Color.safetyAmber)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.safetyAmber.opacity(0.14))
                                        .cornerRadius(4)
                                }
                                .padding(.horizontal, 20)
                                
                                ForEach(Array(parsedBatch.enumerated()), id: \.offset) { idx, item in
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack(alignment: .top, spacing: 8) {
                                            Text("#\(idx + 1)")
                                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                                .foregroundColor(Color.safetyAmber)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.safetyAmber.opacity(0.15))
                                                .cornerRadius(4)
                                            
                                            Text(item.title)
                                                .font(.system(size: 15, weight: .bold))
                                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                            
                                            Spacer()
                                            
                                            Button(action: {
                                                if idx < parsedBatch.count {
                                                    parsedBatch.remove(at: idx)
                                                }
                                            }) {
                                                Image(systemName: "xmark.circle.fill")
                                                    .font(.system(size: 17))
                                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        
                                        HStack(spacing: 6) {
                                            previewPill(icon: item.trade.iconName, text: item.trade.rawValue, color: Color.safetyAmber, isDark: isDark)
                                            previewPill(icon: "exclamationmark.circle.fill", text: item.severity.rawValue, color: item.severity.color, isDark: isDark)
                                        }
                                        
                                        Label("\(item.location) • \(item.assignee)", systemImage: "mappin.and.ellipse")
                                            .font(.system(size: 12))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                        
                                        if !item.recommendedAction.isEmpty {
                                            Text(item.recommendedAction)
                                                .font(.system(size: 12.5))
                                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        }
                                    }
                                    .padding(12)
                                    .background(Color.adaptiveCard(isDark: isDark))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.safetyAmber.opacity(0.35), lineWidth: 1)
                                    )
                                    .padding(.horizontal, 20)
                                }
                            }
                        } else if !isWalkthroughMode, let preview = parsedPreview, !activeTranscript.isEmpty && !isRecording {
                            VStack(alignment: .leading, spacing: 12) {
                                // Title + Engine Badge
                                HStack(alignment: .top, spacing: 8) {
                                    Text(preview.title)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    Text(preview.source.displayTag)
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(preview.source.badgeColor)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(preview.source.badgeColor.opacity(0.15))
                                        .cornerRadius(5)
                                }
                                
                                // Row 1: Trade + Severity
                                HStack(spacing: 8) {
                                    previewPill(icon: preview.trade.iconName, text: preview.trade.rawValue, color: Color.safetyAmber, isDark: isDark)
                                    previewPill(icon: "exclamationmark.circle.fill", text: preview.severity.rawValue, color: preview.severity.color, isDark: isDark)
                                }
                                
                                // Row 2: Location & Assignee
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(preview.location, systemImage: "mappin.and.ellipse")
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    
                                    if preview.assignee != "Unassigned" {
                                        Label(preview.assignee, systemImage: "person.badge.shield.checkmark")
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    }
                                }
                                
                                // Full Directive (Never Cut Off)
                                if !preview.recommendedAction.isEmpty {
                                    Text(preview.recommendedAction)
                                        .font(.system(size: 13))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        .lineSpacing(3)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.adaptiveInputBackground(isDark: isDark))
                                        .cornerRadius(8)
                                }
                            }
                            .padding(14)
                            .background(Color.adaptiveCard(isDark: isDark))
                            .cornerRadius(14)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.safetyAmber.opacity(0.4), lineWidth: 1)
                            )
                            .padding(.horizontal, 20)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(.bottom, 16)
                }
                
                // 4. Bottom Action Bar
                VStack(spacing: 10) {
                    if isRecording {
                        Button(action: toggleRecording) {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 10, height: 10)
                                Text("Done Speaking")
                                    .font(.system(size: 15, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .nativeGlassTinted(color: Color.statusRed, cornerRadius: 14)
                        }
                    } else if !activeTranscript.isEmpty {
                        HStack(spacing: 10) {
                            Button(action: {
                                userEditedTranscript = ""
                                speechService.transcript = ""
                                parsedPreview = nil
                                parsedBatch = []
                                toggleRecording()
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.counterclockwise")
                                    Text("Redo")
                                }
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 15)
                                .nativeGlassRounded(cornerRadius: 14, isDark: isDark, interactive: true)
                            }
                            
                            Button(action: logReviewedDefect) {
                                HStack(spacing: 8) {
                                    if isLogging {
                                        ProgressView().tint(.white)
                                    } else {
                                        Text(isWalkthroughMode && !parsedBatch.isEmpty ? "Add \(parsedBatch.count) \(parsedBatch.count == 1 ? "Issue" : "Issues")" : "Add Issue")
                                            .font(.system(size: 15, weight: .bold))
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 14)
                            }
                            .disabled(isLogging || isAnalyzing)
                        }
                    } else {
                        Button(action: toggleRecording) {
                            HStack(spacing: 8) {
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 16))
                                Text("Tap to Speak")
                                    .font(.system(size: 15, weight: .bold))
                            }
                            .foregroundColor(isDark ? Color.white : Color.primaryNavy)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .nativeGlassRounded(cornerRadius: 14, isDark: isDark, interactive: true)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .dismissKeyboardSupport()
        .presentationDetents([.medium, .large], selection: $selectedDetent)
        .presentationDragIndicator(.visible)
        .onAppear {
            if !speechService.isRecording {
                toggleRecording()
            }
        }
    }
    
    @ViewBuilder
    private func statusPill(isRecording: Bool, isDark: Bool) -> some View {
        let pillColor: Color = isRecording ? .statusRed : (isAnalyzing ? .safetyAmber : (parsedPreview?.source.badgeColor ?? .statusGreen))
        let labelText: String = {
            if isRecording { return "Listening" }
            if isAnalyzing { return "Analyzing..." }
            if let b = parsedBatch.first, isWalkthroughMode {
                let ms = Int(b.latencyMs)
                return "\(b.source.displayTag) • \(parsedBatch.count) items • \(ms)ms"
            }
            if let p = parsedPreview, !isWalkthroughMode {
                let ms = Int(p.latencyMs)
                return "\(p.source.displayTag) • \(ms)ms"
            }
            return "Ready"
        }()
        
        HStack(spacing: 6) {
            Circle()
                .fill(pillColor)
                .frame(width: 7, height: 7)
            Text(labelText)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05)))
    }
    
    private func previewPill(icon: String, text: String, color: Color, isDark: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(isDark ? 0.2 : 0.12))
        .foregroundColor(color)
        .cornerRadius(6)
    }
    
    private func toggleRecording() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if speechService.isRecording {
            userEditedTranscript = speechService.stopTranscribing()
            selectedDetent = .large
            analyzeCurrentTranscript()
        } else {
            userEditedTranscript = ""
            speechService.transcript = ""
            parsedPreview = nil
            Task {
                _ = await speechService.startTranscribingChecked()
            }
        }
    }
    
    private func analyzeCurrentTranscript() {
        let text = activeTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        isAnalyzing = true
        Task {
            if isWalkthroughMode {
                let batch = await aiManager.extractMultipleDefects(walkthroughTranscript: text, locationHint: locationHint)
                await MainActor.run {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        self.parsedBatch = batch
                        self.isAnalyzing = false
                        self.selectedDetent = .large
                    }
                }
            } else {
                let extracted = await aiManager.extractDefect(voiceTranscript: text, imageData: nil, locationHint: locationHint)
                await MainActor.run {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        self.parsedPreview = extracted
                        self.isAnalyzing = false
                        self.selectedDetent = .large
                    }
                }
            }
        }
    }
    
    private func logReviewedDefect() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let noteToProcess = activeTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !noteToProcess.isEmpty else { return }
        
        if isWalkthroughMode && !parsedBatch.isEmpty {
            let items = parsedBatch.map { item in
                DefectItem(
                    title: item.title,
                    trade: item.trade,
                    severity: item.severity,
                    location: item.location,
                    recommendedAction: item.recommendedAction,
                    notes: noteToProcess,
                    assignee: item.assignee,
                    status: .open,
                    rawVoiceTranscript: noteToProcess,
                    inferenceSource: item.source,
                    createdAt: Date(),
                    photoDataList: []
                )
            }
            if let onBatch = onCapturedBatch {
                onBatch(items)
            } else {
                for d in items { onCaptured(d) }
            }
            presentationMode.wrappedValue.dismiss()
            return
        }
        
        if let existing = parsedPreview {
            let newDefect = DefectItem(
                title: existing.title,
                trade: existing.trade,
                severity: existing.severity,
                location: existing.location,
                recommendedAction: existing.recommendedAction,
                notes: noteToProcess,
                assignee: existing.assignee,
                status: .open,
                rawVoiceTranscript: noteToProcess,
                inferenceSource: existing.source,
                createdAt: Date(),
                photoDataList: []
            )
            onCaptured(newDefect)
            presentationMode.wrappedValue.dismiss()
            return
        }
        
        isLogging = true
        Task {
            let extracted = await aiManager.extractDefect(voiceTranscript: noteToProcess, imageData: nil, locationHint: locationHint)
            let newDefect = DefectItem(
                title: extracted.title,
                trade: extracted.trade,
                severity: extracted.severity,
                location: extracted.location,
                recommendedAction: extracted.recommendedAction,
                notes: noteToProcess,
                assignee: extracted.assignee,
                status: .open,
                rawVoiceTranscript: noteToProcess,
                inferenceSource: extracted.source,
                createdAt: Date(),
                photoDataList: []
            )
            
            await MainActor.run {
                isLogging = false
                onCaptured(newDefect)
                presentationMode.wrappedValue.dismiss()
            }
        }
    }
}


// MARK: - Hand-drawn Curvy Pointer Arrow for Empty State
private struct CurvyPointerArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let start = CGPoint(x: rect.minX + 6, y: rect.minY + 4)
        let end = CGPoint(x: rect.maxX - 8, y: rect.maxY - 6)
        path.move(to: start)
        path.addCurve(
            to: end,
            control1: CGPoint(x: rect.minX + 4, y: rect.midY + 14),
            control2: CGPoint(x: rect.maxX - 4, y: rect.minY + 14)
        )
        // Arrowhead
        path.move(to: CGPoint(x: end.x - 10, y: end.y - 4))
        path.addLine(to: end)
        path.addLine(to: CGPoint(x: end.x + 2, y: end.y - 11))
        return path
    }
}

// MARK: - Walkthrough Clip Processor & Auto-Sync Helper
@MainActor
public enum WalkthroughClipProcessor {
    public static func processClip(at index: Int, in session: Binding<InspectionSession>) async {
        let clips = session.wrappedValue.walkthroughClips
        guard index < clips.count else { return }
        let clip = clips[index]
        guard clip.status != .processing else { return }
        
        let aiManager = HybridAIManager.shared
        if aiManager.isOfflineModeForced || !aiManager.isNetworkAvailable {
            session.wrappedValue.walkthroughClips[index].status = .pendingSync
            return
        }
        
        session.wrappedValue.walkthroughClips[index].status = .processing
        session.wrappedValue.walkthroughClips[index].errorMessage = nil
        
        if let result = await aiManager.processWalkthroughClip(clip, locationHint: nil) {
            var createdDefects: [DefectItem] = []
            for entry in result.defects {
                let matchedPhotos = entry.photoIndices.compactMap { pIdx -> Data? in
                    guard pIdx >= 0, pIdx < clip.photos.count else { return nil }
                    return clip.photos[pIdx].imageData
                }
                let item = DefectItem(
                    title: entry.output.title,
                    trade: entry.output.trade,
                    severity: entry.output.severity,
                    location: entry.output.location,
                    recommendedAction: entry.output.recommendedAction,
                    notes: "From audio walkthrough: \(result.clipTitle)",
                    assignee: entry.output.assignee,
                    status: .open,
                    rawVoiceTranscript: "",
                    inferenceSource: .cloudFallback,
                    createdAt: Date(),
                    photoDataList: Array(matchedPhotos.prefix(4))
                )
                createdDefects.append(item)
            }
            
            guard let targetIdx = session.wrappedValue.walkthroughClips.firstIndex(where: { $0.id == clip.id }) else { return }
            if createdDefects.isEmpty {
                session.wrappedValue.walkthroughClips[targetIdx].status = .failed
                session.wrappedValue.walkthroughClips[targetIdx].errorMessage = "No issues detected in this recording. Try speaking closer to the mic or re-recording."
                return
            }
            
            for d in createdDefects.reversed() {
                session.wrappedValue.defects.insert(d, at: 0)
            }
            session.wrappedValue.walkthroughClips[targetIdx].title = result.clipTitle
            session.wrappedValue.walkthroughClips[targetIdx].status = .processed
            session.wrappedValue.walkthroughClips[targetIdx].generatedIssueCount = createdDefects.count
        } else {
            guard let targetIdx = session.wrappedValue.walkthroughClips.firstIndex(where: { $0.id == clip.id }) else { return }
            session.wrappedValue.walkthroughClips[targetIdx].status = aiManager.isNetworkAvailable ? .failed : .pendingSync
            session.wrappedValue.walkthroughClips[targetIdx].errorMessage = aiManager.lastWalkthroughError ?? "Could not process right now."
        }
    }
    
    public static func syncPendingClips(in session: Binding<InspectionSession>) async {
        let aiManager = HybridAIManager.shared
        guard aiManager.isNetworkAvailable && !aiManager.isOfflineModeForced else { return }
        let count = session.wrappedValue.walkthroughClips.count
        for idx in 0..<count {
            if session.wrappedValue.walkthroughClips[idx].status == .pendingSync {
                await processClip(at: idx, in: session)
            }
        }
    }
}

// MARK: - Project Audio Walkthrough Recordings Vault
public struct WalkthroughRecordingsView: View {
    @Binding public var session: InspectionSession
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var recorder = WalkthroughAudioRecorder.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    
    @State private var currentClipPhotos: [TimestampedPhoto] = []
    @State private var showingCamera: Bool = false
    @State private var showingLibrary: Bool = false
    @State private var pendingSilentStop: (fileName: String, duration: Double)? = nil
    @State private var showingSilentDiscardAlert: Bool = false
    @State private var recentlyAddedIssues: Int = 0
    
    public init(session: Binding<InspectionSession>) {
        self._session = session
    }
    
    private var unprocessedCount: Int {
        session.walkthroughClips.filter { $0.status == .recorded || $0.status == .pendingSync || $0.status == .failed }.count
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        VStack(spacing: 0) {
            // Top Bar
            HStack {
                Button(action: {
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .frame(width: 38, height: 38)
                        .nativeGlassCircle(isDark: isDark)
                }
                
                Spacer()
                
                Text("Walk & Record")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                
                Spacer()
                
                Color.clear.frame(width: 36, height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 10)
            
            if recentlyAddedIssues > 0 {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Color.statusGreen)
                    Text("\(recentlyAddedIssues) \(recentlyAddedIssues == 1 ? "issue" : "issues") added")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    Spacer()
                    Button(action: {
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Text("View Issues")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 10)
                    }
                    .buttonStyle(.plain)
                }
                .padding(12)
                .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            
            List {
                // 1. Live Audio + Timestamped Photo Recorder Console
                if recorder.isRecording {
                    VStack(spacing: 14) {
                        HStack {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(recorder.isPaused ? Color.safetyAmber : Color.statusRed)
                                    .frame(width: 9, height: 9)
                                Text(recorder.isPaused ? (recorder.autoPausedDueToSilence ? "Auto-Paused (Silence)" : "Paused") : "Recording")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(recorder.isPaused ? Color.safetyAmber : Color.statusRed)
                            }
                            Spacer()
                            Text(formatTime(recorder.elapsedSeconds))
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        }
                        
                        if !currentClipPhotos.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Array(currentClipPhotos.enumerated()), id: \.element.id) { idx, photo in
                                        if let uiImg = UIImage(data: photo.imageData) {
                                            ZStack(alignment: .bottomLeading) {
                                                Image(uiImage: uiImg)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fill)
                                                    .frame(width: 64, height: 64)
                                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                                Text(formatTime(photo.timestampSeconds))
                                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                                    .foregroundColor(.white)
                                                    .padding(.horizontal, 4)
                                                    .padding(.vertical, 2)
                                                    .background(Color.black.opacity(0.75))
                                                    .cornerRadius(4)
                                                    .padding(3)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Live cue so user knows they can speak continuously & attach photos
                        HStack(spacing: 8) {
                            Text("Speak each issue as you walk — snap a photo anytime.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            Spacer()
                            Button(action: { showingLibrary = true }) {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            }
                            .buttonStyle(.plain)
                        }
                        
                        // Recorder Controls: Pause/Resume | 1-Tap Snap Photo | Stop
                        HStack(spacing: 10) {
                            Button(action: {
                                if recorder.isPaused {
                                    recorder.resumeRecording()
                                } else {
                                    recorder.pauseRecording(autoTriggered: false)
                                }
                            }) {
                                HStack(spacing: 5) {
                                    Image(systemName: recorder.isPaused ? "play.fill" : "pause.fill")
                                    Text(recorder.isPaused ? "Resume" : "Pause")
                                }
                                .font(.system(size: 14, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                .nativeGlassRounded(cornerRadius: 12, isDark: isDark, interactive: true)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: { showingCamera = true }) {
                                HStack(spacing: 5) {
                                    Image(systemName: "camera.fill")
                                    Text("Snap (\(currentClipPhotos.count))")
                                }
                                .font(.system(size: 14, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .foregroundColor(.white)
                                .nativeGlassTinted(color: Color.primaryNavy, cornerRadius: 12)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: stopAndSaveClip) {
                                HStack(spacing: 5) {
                                    Image(systemName: "stop.fill")
                                    Text("Stop")
                                }
                                .font(.system(size: 14, weight: .bold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                .foregroundColor(.white)
                                .nativeGlassTinted(color: Color.statusRed, cornerRadius: 12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(14)
                    .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else {
                    VStack(spacing: 12) {
                        Button(action: {
                            currentClipPhotos = []
                            recorder.startNewRecording()
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "mic.circle.fill")
                                    .font(.system(size: 20))
                                Text("Start Walk & Record")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .foregroundColor(.white)
                            .nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 14)
                        }
                        .buttonStyle(.plain)
                        
                        if let recErr = recorder.errorMessage, !recErr.isEmpty {
                            Text(recErr)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Color.statusRed)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        
                        if !session.walkthroughClips.isEmpty {
                            HStack(spacing: 6) {
                                walkStepCue(icon: "mic.fill", text: "Walk & speak", isDark: isDark)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                walkStepCue(icon: "camera.fill", text: "Snap photos", isDark: isDark)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                walkStepCue(icon: "checkmark.circle.fill", text: "Stop to save", isDark: isDark)
                            }
                            .padding(.top, 2)
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                
                // Plain Auto-pause toggle (no glass encapsulation)
                Toggle(isOn: $recorder.autoPauseOnSilence) {
                    Text("Auto-pause after 15s of silence")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                }
                .tint(Color.safetyAmber)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 10, trailing: 20))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                
                // 2. Saved Recordings Header + Process All (or Minimal Empty Guide)
                if session.walkthroughClips.isEmpty && !recorder.isRecording {
                    VStack(spacing: 18) {
                        HStack(alignment: .center, spacing: 4) {
                            walkVisualTile(
                                step: "1",
                                icon: "figure.walk",
                                badgeIcon: "waveform",
                                label: "Walk & speak",
                                isDark: isDark
                            )
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.45))
                                .padding(.bottom, 22)
                            walkVisualTile(
                                step: "2",
                                icon: "camera.viewfinder",
                                badgeIcon: "photo.fill",
                                label: "Snap photos",
                                isDark: isDark
                            )
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.45))
                                .padding(.bottom, 22)
                            walkVisualTile(
                                step: "3",
                                icon: "checklist.checked",
                                badgeIcon: "sparkles",
                                label: "Stop to save",
                                isDark: isDark
                            )
                        }
                        .frame(maxWidth: .infinity)
                        
                        Text("Speak room to room. Photos auto-match to each issue.")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 72)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowInsets(EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else if !session.walkthroughClips.isEmpty {
                    Section(header:
                        HStack {
                            Text("Saved Recordings (\(session.walkthroughClips.count))")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            Spacer()
                            if unprocessedCount > 0 {
                                Button("Process All (\(unprocessedCount))") {
                                    Task {
                                        let beforeCount = session.defects.count
                                        for idx in 0..<session.walkthroughClips.count {
                                            let st = session.walkthroughClips[idx].status
                                            if st == .recorded || st == .pendingSync || st == .failed {
                                                await WalkthroughClipProcessor.processClip(at: idx, in: $session)
                                            }
                                        }
                                        let delta = session.defects.count - beforeCount
                                        if delta > 0 {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                                recentlyAddedIssues += delta
                                            }
                                        }
                                    }
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color.safetyAmber)
                            }
                        }
                        .textCase(nil)
                    ) {
                        ForEach(Array(session.walkthroughClips.enumerated()), id: \.element.id) { idx, clip in
                            clipRow(clip: clip, index: idx, isDark: isDark)
                        }
                    }
                }
                
                Color.clear
                    .frame(height: 80)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
        .background(Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea())
        .navigationBarHidden(true)
        .sheet(isPresented: $showingCamera) {
            ImagePicker(sourceType: .camera) { img in
                if let compressed = img.jpegData(compressionQuality: 0.75) {
                    currentClipPhotos.append(TimestampedPhoto(timestampSeconds: recorder.elapsedSeconds, imageData: compressed))
                    recorder.resetSilenceCounter()
                }
            }
        }
        .sheet(isPresented: $showingLibrary) {
            MultiImagePicker(selectionLimit: 4) { images in
                for img in images {
                    if let compressed = img.jpegData(compressionQuality: 0.75) {
                        currentClipPhotos.append(TimestampedPhoto(timestampSeconds: recorder.elapsedSeconds, imageData: compressed))
                    }
                }
                recorder.resetSilenceCounter()
            }
        }
        .alert("No Speech Detected", isPresented: $showingSilentDiscardAlert) {
            Button("Discard", role: .destructive) {
                if let pending = pendingSilentStop {
                    try? FileManager.default.removeItem(at: WalkthroughAudioRecorder.fileURL(for: pending.fileName))
                }
                pendingSilentStop = nil
                currentClipPhotos = []
            }
            Button("Keep Anyway") {
                if let pending = pendingSilentStop {
                    saveClipToSession(fileName: pending.fileName, duration: pending.duration)
                }
                pendingSilentStop = nil
            }
        } message: {
            Text("This recording appears to be silent. Would you like to discard it or keep it?")
        }
        .onAppear {
            AppNavigationState.shared.isTabBarVisible = true
        }
        .onChange(of: aiManager.isNetworkAvailable) { _, isOnline in
            if isOnline {
                Task { await WalkthroughClipProcessor.syncPendingClips(in: $session) }
            }
        }
    }
    
    @ViewBuilder
    private func walkVisualTile(step: String, icon: String, badgeIcon: String, label: String, isDark: Bool) -> some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.safetyAmber.opacity(isDark ? 0.14 : 0.10))
                .frame(width: 52, height: 52)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(Color.safetyAmber)
                )
            
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
    }
    
    @ViewBuilder
    private func walkGuideRow(icon: String, title: String, detail: String, isDark: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.safetyAmber.opacity(isDark ? 0.18 : 0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color.safetyAmber)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                Text(detail)
                    .font(.system(size: 13.5))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    
    @ViewBuilder
    private func walkStepCue(icon: String, text: String, isDark: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color.safetyAmber)
            Text(text)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
    }
    
    @ViewBuilder
    private func clipRow(clip: AudioWalkthroughClip, index: Int, isDark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(statusColor(clip.status).opacity(0.14))
                        .frame(width: 44, height: 44)
                    Image(systemName: clip.status == .processed ? "checkmark.circle.fill" : "waveform")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(statusColor(clip.status))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(clip.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .fixedSize(horizontal: false, vertical: true)
                    
                    HStack(spacing: 6) {
                        Text(formatTime(clip.durationSeconds))
                        Text("•")
                        Text("\(clip.photos.count) \(clip.photos.count == 1 ? "photo" : "photos")")
                        if clip.generatedIssueCount > 0 {
                            Text("•")
                            Text("\(clip.generatedIssueCount) issues")
                                .foregroundColor(Color.statusGreen)
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    
                    if clip.status == .failed, let err = clip.errorMessage, !err.isEmpty {
                        Text(err)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color.statusRed)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if clip.status == .pendingSync {
                        Text("Queued offline — will auto-process when online")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color.safetyAmber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                
                Spacer(minLength: 8)
                
                if clip.status == .processing {
                    ProgressView().tint(Color.safetyAmber)
                } else if clip.status != .processed {
                    Button(action: {
                        Task {
                            await WalkthroughClipProcessor.processClip(at: index, in: $session)
                        }
                    }) {
                        Text(clip.status == .pendingSync ? "Queued" : "Process")
                            .font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(statusColor(clip.status).opacity(0.16))
                            .foregroundColor(statusColor(clip.status))
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .fixedSize(horizontal: true, vertical: false)
                } else {
                    Text("Done")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(Color.statusGreen)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            
            if !clip.photos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(clip.photos) { photo in
                            if let uiImg = UIImage(data: photo.imageData) {
                                ZStack(alignment: .bottomLeading) {
                                    Image(uiImage: uiImg)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 56, height: 56)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    Text(formatTime(photo.timestampSeconds))
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 4)
                                        .padding(.vertical, 2)
                                        .background(Color.black.opacity(0.75))
                                        .cornerRadius(4)
                                        .padding(3)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(12)
        .nativeGlassRounded(cornerRadius: 12, isDark: isDark)
        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                if index < session.walkthroughClips.count {
                    let file = session.walkthroughClips[index].audioFileName
                    try? FileManager.default.removeItem(at: WalkthroughAudioRecorder.fileURL(for: file))
                    session.walkthroughClips.remove(at: index)
                }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
    
    private func stopAndSaveClip() {
        guard let result = recorder.stopRecording() else { return }
        if !result.hadSpeech && currentClipPhotos.isEmpty {
            pendingSilentStop = (fileName: result.fileName, duration: result.duration)
            showingSilentDiscardAlert = true
        } else {
            saveClipToSession(fileName: result.fileName, duration: result.duration)
        }
    }
    
    private func saveClipToSession(fileName: String, duration: Double) {
        let nextNum = session.walkthroughClips.count + 1
        let isOnline = aiManager.isNetworkAvailable && !aiManager.isOfflineModeForced
        let clip = AudioWalkthroughClip(
            title: "Recording \(nextNum)",
            audioFileName: fileName,
            durationSeconds: duration,
            photos: currentClipPhotos,
            status: isOnline ? .recorded : .pendingSync
        )
        session.walkthroughClips.insert(clip, at: 0)
        currentClipPhotos = []
    }
    
    private func statusColor(_ status: ClipProcessingStatus) -> Color {
        switch status {
        case .recorded: return Color.safetyAmber
        case .pendingSync: return Color.statusBlue
        case .processing: return Color.safetyAmber
        case .processed: return Color.statusGreen
        case .failed: return Color.statusRed
        }
    }
    
    private func formatTime(_ seconds: Double) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
