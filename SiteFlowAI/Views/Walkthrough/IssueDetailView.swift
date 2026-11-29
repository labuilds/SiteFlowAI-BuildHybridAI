import SwiftUI
import UIKit

public struct IssueDetailView: View {
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var speechService = SpeechRecognitionService.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var issueSettings = IssueSettingsStore.shared
    
    // Issue State
    @State private var issueId: String
    @State private var title: String
    @State private var assignee: String
    @State private var selectedTrade: TradeCategory
    @State private var selectedSeverity: DefectSeverity
    @State private var selectedStatus: DefectStatus
    @State private var comments: String
    @State private var voiceTranscript: String
    @State private var location: String
    @State private var photoDataList: [Data]
    @State private var isNewIssue: Bool
    @State private var inferenceSource: InferenceSource
    @State private var createdAt: Date
    
    // Photo Picker & Annotation Sheets
    @State private var showingImagePicker: Bool = false
    @State private var showingMultiPhotoPicker: Bool = false
    @State private var imagePickerSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var showingSourceActionSheet: Bool = false
    @State private var showingIssueSettings: Bool = false
    @State private var annotatingPhotoIndex: Int? = nil
    
    // Voice Dictation & Photo Fill State
    @State private var isDictating: Bool = false
    @State private var isReanalyzing: Bool = false
    @State private var isFillingFromPhoto: Bool = false
    @State private var voicePromptMessage: String = ""
    @State private var showingVoiceBanner: Bool = false
    @State private var showingPermissionAlert: Bool = false
    @State private var showTranscriptEditor: Bool = false
    @State private var isKeyboardVisible: Bool = false
    
    public var onSave: (DefectItem) -> Void
    
    public init(defect: DefectItem? = nil, onSave: @escaping (DefectItem) -> Void) {
        if let d = defect {
            _issueId = State(initialValue: d.id)
            _title = State(initialValue: d.title)
            _assignee = State(initialValue: d.assignee)
            _selectedTrade = State(initialValue: d.trade)
            _selectedSeverity = State(initialValue: d.severity)
            _selectedStatus = State(initialValue: d.status)
            _comments = State(initialValue: d.notes)
            _voiceTranscript = State(initialValue: d.rawVoiceTranscript)
            _location = State(initialValue: d.location)
            _photoDataList = State(initialValue: d.photoDataList)
            _isNewIssue = State(initialValue: false)
            _inferenceSource = State(initialValue: d.inferenceSource)
            _createdAt = State(initialValue: d.createdAt)
        } else {
            let settings = IssueSettingsStore.shared
            _issueId = State(initialValue: UUID().uuidString)
            _title = State(initialValue: settings.defaultTitle)
            _assignee = State(initialValue: settings.defaultAssignee)
            _selectedTrade = State(initialValue: .general)
            _selectedSeverity = State(initialValue: .medium)
            _selectedStatus = State(initialValue: .open)
            _comments = State(initialValue: settings.defaultComments)
            _voiceTranscript = State(initialValue: "")
            _location = State(initialValue: "")
            _photoDataList = State(initialValue: [])
            _isNewIssue = State(initialValue: true)
            _inferenceSource = State(initialValue: .onDevice)
            _createdAt = State(initialValue: Date())
        }
        self.onSave = onSave
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        VStack(spacing: 0) {
            // Custom Page Top Bar (Matches ProjectDetailView)
            HStack {
                Button(action: {
                    autosaveIfNeeded()
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .frame(width: 38, height: 38)
                        .nativeGlassCircle(isDark: isDark)
                }
                
                Spacer()
                
                Text(isNewIssue ? "Add Issue" : (title.isEmpty ? "Edit Issue" : title))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    .lineLimit(1)
                
                Spacer()
                
                Button(action: {
                    showingIssueSettings = true
                }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .frame(width: 38, height: 38)
                        .nativeGlassCircle(isDark: isDark)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(Color.adaptiveCanvas(isDark: isDark))
            
            ZStack(alignment: .bottom) {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // 1. Photos Carousel / Add Photo (Max 4)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Photos (\(photoDataList.count)/4)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                Spacer()
                            }
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    // Add Photo Inline Popover Menu (Max 4 Photos)
                                    if photoDataList.count < 4 {
                                        Menu {
                                            Button(action: {
                                                imagePickerSource = .camera
                                                showingImagePicker = true
                                            }) {
                                                Label("Take Photo", systemImage: "camera")
                                            }
                                            
                                            Button(action: {
                                                showingMultiPhotoPicker = true
                                            }) {
                                                Label("Choose from Library", systemImage: "photo.on.rectangle")
                                            }
                                        } label: {
                                            VStack(spacing: 6) {
                                                Image(systemName: "camera.fill")
                                                    .font(.system(size: 22))
                                                    .foregroundColor(Color.safetyAmber)
                                                Text("Add Photo")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundColor(Color.safetyAmber)
                                            }
                                            .frame(width: 100, height: 100)
                                            .background(Color.adaptiveCard(isDark: isDark))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .strokeBorder(
                                                        Color.safetyAmber.opacity(0.8),
                                                        style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])
                                                    )
                                            )
                                        }
                                    }
                                    
                                    // Attached Photos Thumbnails
                                    ForEach(Array(photoDataList.enumerated()), id: \.offset) { idx, data in
                                        if let uiImg = UIImage(data: data) {
                                            ZStack(alignment: .topTrailing) {
                                                Image(uiImage: uiImg)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fill)
                                                    .frame(width: 100, height: 100)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 12)
                                                            .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                                                    )
                                                    .onTapGesture {
                                                        annotatingPhotoIndex = idx
                                                    }
                                                
                                                // Compact Annotate Icon (non-blocking)
                                                Image(systemName: "pencil.tip.crop.circle.fill")
                                                    .font(.system(size: 14))
                                                    .padding(4)
                                                    .background(Circle().fill(Color.black.opacity(0.65)))
                                                    .foregroundColor(.white)
                                                    .padding(6)
                                                    .frame(width: 100, height: 100, alignment: .bottomLeading)
                                                    .allowsHitTesting(false)
                                                
                                                // Delete Photo Button (Clean Hit Target)
                                                Button(action: {
                                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                                    if idx < photoDataList.count {
                                                        photoDataList.remove(at: idx)
                                                    }
                                                }) {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .font(.system(size: 20))
                                                        .foregroundColor(.white)
                                                        .background(Circle().fill(Color.black.opacity(0.7)))
                                                        .frame(width: 30, height: 30)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.plain)
                                                .zIndex(10)
                                            }
                                            .frame(width: 100, height: 100)
                                        }
                                    }
                                }
                            }
                        }
                        
                        // Quiet AI Status Pill (Human-readable, no developer jargon)
                        if !isNewIssue || showingVoiceBanner {
                            let labelText: String = {
                                switch inferenceSource {
                                case .onDevice: return "Auto-filled on device"
                                case .cloudFallback: return "Auto-filled with Cloud AI"
                                case .cloudSynthesis: return "Synthesized with Cloud AI"
                                case .pendingCloudSync: return "Queued for Cloud AI on reconnect"
                                }
                            }()
                            
                            HStack(spacing: 6) {
                                Image(systemName: inferenceSource == .onDevice ? "bolt.fill" : (inferenceSource == .pendingCloudSync ? "clock.arrow.circlepath" : "sparkles"))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(inferenceSource.badgeColor)
                                Text(labelText)
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(inferenceSource.badgeColor)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(inferenceSource.badgeColor.opacity(isDark ? 0.12 : 0.08))
                            .cornerRadius(8)
                        }
                        
                        // 2. Voice Auto-Fill Status Confirmation
                        if showingVoiceBanner && !voicePromptMessage.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 11))
                                    .foregroundColor(inferenceSource.badgeColor)
                                Text(voicePromptMessage)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                Spacer()
                            }
                            .padding(.horizontal, 4)
                        }
                        
                        // Subtle one-tap "Fill from photo" chip — only when Title & Comments are still blank
                        if !photoDataList.isEmpty &&
                            title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                            comments.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                            !isDictating {
                            HStack {
                                Button(action: fillFromPhoto) {
                                    HStack(spacing: 6) {
                                        if isFillingFromPhoto {
                                            ProgressView()
                                                .scaleEffect(0.75)
                                                .tint(Color.safetyAmber)
                                        } else {
                                            Image(systemName: "sparkles")
                                                .font(.system(size: 12, weight: .semibold))
                                        }
                                        Text(isFillingFromPhoto ? "Reading photo..." : "Fill from photo")
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundColor(Color.safetyAmber)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .nativeGlassRounded(cornerRadius: 10, isDark: isDark)
                                }
                                .disabled(isFillingFromPhoto)
                                Spacer()
                            }
                        }
                        
                            // Saved Voice Transcript (Collapsible so form fields stay visible)
                        if !voiceTranscript.isEmpty && !isDictating {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Button(action: {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            showTranscriptEditor.toggle()
                                        }
                                    }) {
                                        HStack(spacing: 5) {
                                            Text("Voice Note")
                                                .font(.system(size: 13, weight: .semibold))
                                            Image(systemName: showTranscriptEditor ? "chevron.up" : "chevron.down")
                                                .font(.system(size: 10.5, weight: .bold))
                                        }
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    }
                                    Spacer()
                                    Button(action: reanalyzeVoiceTranscript) {
                                        HStack(spacing: 4) {
                                            if isReanalyzing {
                                                ProgressView().scaleEffect(0.7).tint(Color.safetyAmber)
                                            } else {
                                                Image(systemName: "sparkles")
                                                    .font(.system(size: 11, weight: .bold))
                                            }
                                            Text(isReanalyzing ? "Analyzing..." : "Re-analyze")
                                                .font(.system(size: 12.5, weight: .bold))
                                        }
                                        .foregroundColor(Color.safetyAmber)
                                    }
                                    .disabled(isReanalyzing)
                                }
                                
                                if showTranscriptEditor {
                                    TextField("Edit voice note...", text: $voiceTranscript, axis: .vertical)
                                        .font(.system(size: 14))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        .lineLimit(3...8)
                                        .padding(12)
                                        .background(Color.adaptiveInputBackground(isDark: isDark))
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                        )
                                } else {
                                    Text(voiceTranscript)
                                        .font(.system(size: 13))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                        .lineLimit(2)
                                        .onTapGesture {
                                            withAnimation(.easeInOut(duration: 0.2)) {
                                                showTranscriptEditor = true
                                            }
                                        }
                                }
                            }
                        }
                        
                        // 3. Title Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Title")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            TextField("e.g. Crack in concrete wall", text: $title)
                                .font(.system(size: 16))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                )
                        }
                        
                        // 4. Assignee Input
                        if issueSettings.showAssignee {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Assignee")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    Spacer()
                                    if !issueSettings.savedAssignees.isEmpty {
                                        Menu("Pick Crew") {
                                            ForEach(issueSettings.savedAssignees, id: \.self) { person in
                                                Button(person) {
                                                    assignee = person
                                                }
                                            }
                                        }
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(Color.safetyAmber)
                                    }
                                }
                                
                                HStack {
                                    Image(systemName: "person.fill")
                                        .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                                    TextField("e.g. Apex Masonry / Subcontractor", text: $assignee)
                                        .font(.system(size: 15))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                )
                            }
                        }
                        
                        // 5. Category / Trade Dropdown
                        if issueSettings.showCategory {
                            VStack(alignment: .leading, spacing: 6) {
                            Text("Category")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            Menu {
                                ForEach(TradeCategory.allCases, id: \.self) { trade in
                                    Button(action: {
                                        selectedTrade = trade
                                    }) {
                                        HStack {
                                            Text(trade.rawValue)
                                            Spacer()
                                            Image(systemName: trade.iconName)
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: selectedTrade.iconName)
                                        .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                                    Text(selectedTrade.rawValue)
                                        .font(.system(size: 15))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 12))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                )
                            }
                        }
                        }
                        
                        // 6. Location Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Location")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundColor(Color.adaptiveIconTint(isDark: isDark))
                                    .padding(.top, 2)
                                TextField("e.g. Building A - 2nd Floor East", text: $location, axis: .vertical)
                                    .font(.system(size: 15))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    .lineLimit(1...5)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color.adaptiveInputBackground(isDark: isDark))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                            )
                        }
                        
                        // 7. Priority Selector (Exact 3-Pill Horizontal Selector from Screenshot 10)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Priority")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            HStack(spacing: 12) {
                                priorityPill(
                                    title: "High",
                                    icon: "exclamationmark.circle.fill",
                                    color: Color.statusRed,
                                    isSelected: selectedSeverity == .high || selectedSeverity == .critical,
                                    isDark: isDark
                                ) {
                                    selectedSeverity = .high
                                }
                                
                                priorityPill(
                                    title: "Medium",
                                    icon: "circle.fill",
                                    color: Color.safetyAmber,
                                    isSelected: selectedSeverity == .medium,
                                    isDark: isDark
                                ) {
                                    selectedSeverity = .medium
                                }
                                
                                priorityPill(
                                    title: "Low",
                                    icon: "arrow.down.circle.fill",
                                    color: Color.statusGreen,
                                    isSelected: selectedSeverity == .low,
                                    isDark: isDark
                                ) {
                                    selectedSeverity = .low
                                }
                            }
                        }
                        
                        // 8. Status Dropdown
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Status")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            Menu {
                                ForEach(DefectStatus.allCases, id: \.self) { status in
                                    Button(action: {
                                        selectedStatus = status
                                    }) {
                                        HStack {
                                            Text(status.rawValue)
                                            if selectedStatus == status {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(selectedStatus.rawValue)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 12))
                                        .foregroundColor(.gray)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color.adaptiveInputBackground(isDark: isDark))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                                )
                            }
                        }
                        
                        // 9. Comments / Notes Text Area (0/500)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Comments")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            VStack(alignment: .trailing, spacing: 6) {
                                TextField("Add notes or repair steps...", text: $comments, axis: .vertical)
                                    .font(.system(size: 15))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                    .lineLimit(4...10)
                                    .frame(minHeight: 80, alignment: .topLeading)
                                
                                Text("\(comments.count)/500")
                                    .font(.system(size: 11))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            }
                            .padding(12)
                            .background(Color.adaptiveInputBackground(isDark: isDark))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                            )
                        }
                        
                        Spacer(minLength: 88)
                    }
                    .padding(16)
                }
                .clipped()
                
                // Fixed Bottom Action Bar (hidden while keyboard is open so Done pill never overlaps Dictate)
                if !isKeyboardVisible {
                    VStack(spacing: 8) {
                        if isDictating && !speechService.transcript.isEmpty {
                            Text("\"\(speechService.transcript)\"")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                .italic()
                                .lineLimit(3)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .nativeGlassRounded(cornerRadius: 10, isDark: isDark)
                                .padding(.horizontal, 16)
                                .transition(.opacity)
                        }
                        
                        Button(action: toggleVoiceDictation) {
                            HStack(spacing: 8) {
                                Image(systemName: isDictating ? "stop.fill" : "mic.fill")
                                    .font(.system(size: 16, weight: .bold))
                                Text(isDictating ? "Stop" : "Dictate")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundColor(.white)
                            .nativeGlassTinted(color: isDictating ? Color.statusRed : Color.primaryNavy, cornerRadius: 12)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 16)
                    }
                    .background(Color.adaptiveCanvas(isDark: isDark))
                }
            }
            .navigationBarHidden(true)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                withAnimation(.easeInOut(duration: 0.15)) { isKeyboardVisible = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                withAnimation(.easeInOut(duration: 0.15)) { isKeyboardVisible = false }
            }
            .onDisappear {
                autosaveIfNeeded()
            }
            .onChange(of: photoDataList) { _, _ in autosaveIfNeeded() }
            .onChange(of: title) { _, _ in autosaveIfNeeded() }
            .onChange(of: comments) { _, _ in autosaveIfNeeded() }
            .onChange(of: selectedTrade) { _, _ in autosaveIfNeeded() }
            .onChange(of: selectedSeverity) { _, _ in autosaveIfNeeded() }
            .onChange(of: selectedStatus) { _, _ in autosaveIfNeeded() }
            .onChange(of: location) { _, _ in autosaveIfNeeded() }
            .onChange(of: assignee) { _, _ in autosaveIfNeeded() }
            .sheet(isPresented: $showingIssueSettings) {
                IssueSettingsSheet()
            }
            .alert("Microphone & Speech Access Needed", isPresented: $showingPermissionAlert) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(speechService.errorMessage ?? "Allow Microphone and Speech Recognition in Settings to use voice dictation.")
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker(sourceType: imagePickerSource) { img in
                    if photoDataList.count < 4, let compressed = img.jpegData(compressionQuality: 0.8) {
                        photoDataList.append(compressed)
                    }
                }
            }
            .sheet(isPresented: $showingMultiPhotoPicker) {
                MultiImagePicker(selectionLimit: max(1, 4 - photoDataList.count)) { images in
                    for img in images {
                        guard photoDataList.count < 4 else { break }
                        if let compressed = img.jpegData(compressionQuality: 0.8) {
                            photoDataList.append(compressed)
                        }
                    }
                }
            }
            .sheet(isPresented: Binding(
                get: { annotatingPhotoIndex != nil },
                set: { if !$0 { annotatingPhotoIndex = nil } }
            )) {
                if let idx = annotatingPhotoIndex, idx < photoDataList.count {
                    PhotoAnnotationView(
                        sourceImageData: photoDataList[idx],
                        onSave: { updatedData in
                            photoDataList[idx] = updatedData
                            annotatingPhotoIndex = nil
                        },
                        onCancel: {
                            annotatingPhotoIndex = nil
                        }
                    )
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .dismissKeyboardSupport()
            .onAppear {
                AppNavigationState.shared.isTabBarVisible = true
            }
        }
    }
    
    // MARK: - Priority Pill Subview
    @ViewBuilder
    private func priorityPill(
        title: String,
        icon: String,
        color: Color,
        isSelected: Bool,
        isDark: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                Text(title)
                    .font(.system(size: 13, weight: .bold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? color.opacity(isDark ? 0.25 : 0.12) : Color.adaptiveCard(isDark: isDark))
            .foregroundColor(isSelected ? color : Color.adaptiveTextSecondary(isDark: isDark))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? color : Color.adaptiveCardBorder(isDark: isDark), lineWidth: isSelected ? 1.8 : 1)
            )
            .cornerRadius(10)
        }
    }
    
    // MARK: - Voice Dictation & Auto-Fill
    private func toggleVoiceDictation() {
        if isDictating {
            // Stop listening and auto-fill
            isDictating = false
            let transcript = speechService.stopTranscribing()
            if transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                voicePromptMessage = ""
                showingVoiceBanner = false
            } else {
                voiceTranscript = transcript
                voicePromptMessage = "Analyzing note..."
                showingVoiceBanner = true
                
                Task {
                    let parsed = await aiManager.extractDefect(
                        voiceTranscript: transcript,
                        imageData: nil,
                        imageDataList: photoDataList,
                        locationHint: location.isEmpty ? nil : location
                    )
                    await MainActor.run {
                        applyParsedDefect(parsed, overwriteComments: true)
                    }
                }
            }
        } else {
            // Request permissions just-in-time and only enter Stop state if recording actually starts
            Task {
                let started = await speechService.startTranscribingChecked()
                await MainActor.run {
                    if started {
                        isDictating = true
                        voicePromptMessage = "Listening... Speak defect, trade, & location."
                        showingVoiceBanner = true
                    } else {
                        isDictating = false
                        showingPermissionAlert = true
                    }
                }
            }
        }
    }
    
    // MARK: - Re-analyze Saved Voice Transcript
    private func reanalyzeVoiceTranscript() {
        hideKeyboard()
        let text = voiceTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        isReanalyzing = true
        
        Task {
            let parsed = await aiManager.extractDefect(
                voiceTranscript: text,
                imageData: nil,
                imageDataList: photoDataList,
                locationHint: location.isEmpty ? nil : location
            )
            await MainActor.run {
                withAnimation(.easeInOut) {
                    applyParsedDefect(parsed, overwriteComments: true)
                    isReanalyzing = false
                }
            }
        }
    }
    
    // MARK: - Fill Empty Fields from Attached Photo(s)
    private func fillFromPhoto() {
        hideKeyboard()
        guard !photoDataList.isEmpty else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        isFillingFromPhoto = true
        
        Task {
            let parsed = await aiManager.extractDefect(
                voiceTranscript: "",
                imageData: nil,
                imageDataList: photoDataList,
                locationHint: location.isEmpty ? nil : location
            )
            await MainActor.run {
                withAnimation(.easeInOut) {
                    applyParsedDefect(parsed, overwriteComments: true)
                    isFillingFromPhoto = false
                }
            }
        }
    }
    
    private func applyParsedDefect(_ parsed: DefectExtractionOutput, overwriteComments: Bool) {
        title = parsed.title
        if overwriteComments || comments.isEmpty {
            comments = parsed.recommendedAction
        } else {
            comments += "\n" + parsed.recommendedAction
        }
        selectedTrade = parsed.trade
        selectedSeverity = parsed.severity
        let extractedLoc = parsed.location.trimmingCharacters(in: .whitespacesAndNewlines)
        if !extractedLoc.isEmpty && extractedLoc != "Unspecified" && extractedLoc != "Active Walk Zone" {
            location = extractedLoc
        }
        if overwriteComments || assignee.isEmpty || assignee == "Unassigned" {
            assignee = parsed.assignee
        }
        inferenceSource = parsed.source
        voicePromptMessage = "\(parsed.trade.rawValue) · \(parsed.severity.rawValue)\(parsed.location.isEmpty ? "" : " · \(parsed.location)")"
        showingVoiceBanner = true
        autosaveIfNeeded()
    }
    
    // MARK: - Auto-Save
    private var hasMeaningfulContent: Bool {
        !isNewIssue ||
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !comments.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !voiceTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !assignee.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !photoDataList.isEmpty
    }
    
    private func autosaveIfNeeded() {
        guard hasMeaningfulContent else { return }
        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Issue" : title
        
        let defect = DefectItem(
            id: issueId,
            title: finalTitle,
            trade: selectedTrade,
            severity: selectedSeverity,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            recommendedAction: comments.isEmpty ? "Inspect and correct" : comments,
            notes: comments,
            assignee: assignee.isEmpty ? "Unassigned" : assignee,
            status: selectedStatus,
            rawVoiceTranscript: voiceTranscript,
            inferenceSource: inferenceSource,
            createdAt: createdAt,
            photoDataList: photoDataList
        )
        
        isNewIssue = false
        onSave(defect)
    }
}


// MARK: - Issue Settings & Crew/Category Presets Sheet
public struct IssueSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var settings = IssueSettingsStore.shared
    @State private var showingAssignees: Bool = false
    @State private var showingCategories: Bool = false
    
    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Visible Fields")) {
                    Toggle("Assignee", isOn: $settings.showAssignee)
                    Toggle("Category", isOn: $settings.showCategory)
                }
                
                Section(header: Text("Lists")) {
                    Button(action: { showingAssignees = true }) {
                        HStack {
                            Text("Manage Assignees")
                                .foregroundColor(.primary)
                            Spacer()
                            Text("\(settings.savedAssignees.count)")
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.secondary.opacity(0.6))
                        }
                        .contentShape(Rectangle())
                    }
                    
                    Button(action: { showingCategories = true }) {
                        HStack {
                            Text("Manage Categories")
                                .foregroundColor(.primary)
                            Spacer()
                            Text("\(settings.savedCategories.count)")
                                .foregroundColor(.secondary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.secondary.opacity(0.6))
                        }
                        .contentShape(Rectangle())
                    }
                }
                
                Section(header: Text("Default Values for New Issues")) {
                    TextField("Default Title", text: $settings.defaultTitle)
                    TextField("Default Assignee", text: $settings.defaultAssignee)
                    TextField("Default Comments", text: $settings.defaultComments)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Issue Settings")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $showingAssignees) {
                ManageCrewListView()
            }
            .navigationDestination(isPresented: $showingCategories) {
                ManageCategoryListView()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

public struct ManagePresetListView: View {
    public let title: String
    public let placeholder: String
    public let emptyHint: String
    @Binding public var items: [String]
    @State private var newItem: String = ""
    
    public var body: some View {
        List {
            Section {
                HStack {
                    TextField(placeholder, text: $newItem)
                    Button(action: addItem) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(Color.safetyAmber)
                    }
                    .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            
            Section {
                let validItems = items.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                if validItems.isEmpty {
                    Text(emptyHint)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                } else {
                    ForEach(validItems, id: \.self) { name in
                        HStack {
                            Text(name)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.primary)
                            Spacer()
                            Button(action: {
                                items.removeAll { $0 == name }
                            }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.red.opacity(0.8))
                                    .padding(6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .onAppear {
            items.removeAll { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func addItem() {
        let trimmed = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !items.contains(trimmed) {
            items.append(trimmed)
        }
        newItem = ""
    }
}

public struct ManageCrewListView: View {
    @ObservedObject private var settings = IssueSettingsStore.shared
    
    public var body: some View {
        ManagePresetListView(
            title: "Manage Assignees",
            placeholder: "Add crew or subcontractor...",
            emptyHint: "No saved assignees yet — Hybrid AI and forms will accept free-form names.",
            items: $settings.savedAssignees
        )
    }
}

public struct ManageCategoryListView: View {
    @ObservedObject private var settings = IssueSettingsStore.shared
    
    public var body: some View {
        ManagePresetListView(
            title: "Manage Categories",
            placeholder: "Add category or trade...",
            emptyHint: "No custom categories yet — default construction trades are used.",
            items: $settings.savedCategories
        )
    }
}
