import SwiftUI

public struct ProjectsListView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var syncService = FirestoreSyncService.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    
    @State private var searchText: String = ""
    @State private var showingNewProjectModal: Bool = false
    @State private var newProjectTitle: String = ""
    @State private var newProjectLocation: String = ""
    @State private var selectedSessionForDetail: InspectionSession? = nil
    
    public init() {}
    
    private var filteredSessions: [InspectionSession] {
        if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return syncService.sessions
        }
        return syncService.sessions.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.siteLocation.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    // Group projects by Month and Year (e.g. "NOVEMBER 2026")
    private var groupedSessions: [(String, [InspectionSession])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        
        let groups = Dictionary(grouping: filteredSessions) { session in
            formatter.string(from: session.auditDate).uppercased()
        }
        
        return groups.sorted { $0.key > $1.key }
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        
                        // 1. Screen Header
                        Text("Projects")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            .padding(.top, 16)
                        
                        // 2. Search Bar
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            
                            TextField("Search projects", text: $searchText)
                                .font(.system(size: 15))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            
                            if !searchText.isEmpty {
                                Button(action: { searchText = "" }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(12)
                        .background(isDark ? Color.white.opacity(0.06) : Color(red: 0.93, green: 0.94, blue: 0.96))
                        .cornerRadius(12)
                        
                        // 3. Grouped Projects List
                        if filteredSessions.isEmpty {
                            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                VStack(spacing: 22) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.safetyAmber.opacity(isDark ? 0.16 : 0.12))
                                            .frame(width: 76, height: 76)
                                        Image(systemName: "folder.badge.plus")
                                            .font(.system(size: 32, weight: .semibold))
                                            .foregroundColor(isDark ? Color.safetyAmberBright : Color.safetyAmber)
                                    }
                                    
                                    VStack(spacing: 6) {
                                        Text("Start your first site inspection")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        
                                        Text("Turn voice notes and site photos into a finished PDF report—even offline.")
                                            .font(.system(size: 14))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                            .multilineTextAlignment(.center)
                                            .padding(.horizontal, 12)
                                    }
                                    
                                    Button(action: {
                                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                        newProjectTitle = ""
                                        newProjectLocation = ""
                                        showingNewProjectModal = true
                                    }) {
                                        HStack(spacing: 8) {
                                            Image(systemName: "plus")
                                                .font(.system(size: 15, weight: .bold))
                                            Text("Create First Project")
                                                .font(.system(size: 15, weight: .bold))
                                        }
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 24)
                                        .padding(.vertical, 14)
                                        .background(isDark ? Color.safetyAmber : Color.primaryNavy)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    
                                    HStack(spacing: 10) {
                                        emptyFeaturePillar(icon: "mic.fill", title: "1. Speak & Snap", subtitle: "Works offline", color: .safetyAmber, isDark: isDark)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.4))
                                            .padding(.bottom, 22)
                                        emptyFeaturePillar(icon: "sparkles", title: "2. AI Organizes", subtitle: "Issues & photos", color: .statusBlue, isDark: isDark)
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.4))
                                            .padding(.bottom, 22)
                                        emptyFeaturePillar(icon: "doc.richtext", title: "3. Export PDF", subtitle: "Ready to send", color: .statusGreen, isDark: isDark)
                                    }
                                    .padding(.top, 8)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 44)
                            } else {
                                VStack(spacing: 12) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 34))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.45))
                                    Text("No matching projects")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 60)
                            }
                        } else {
                            ForEach(groupedSessions, id: \.0) { monthSection, sessions in
                                VStack(alignment: .leading, spacing: 10) {
                                    Text(monthSection)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                        .padding(.top, 8)
                                    
                                    ForEach(sessions) { session in
                                        projectCard(session: session, isDark: isDark)
                                    }
                                }
                            }
                        }
                        
                        Spacer(minLength: 120)
                    }
                    .padding(.horizontal, 18)
                }
                
                // 4. Floating Action Button (+) in Bottom Right
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    newProjectTitle = ""
                    newProjectLocation = ""
                    showingNewProjectModal = true
                }) {
                    Image(systemName: "plus")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 58, height: 58)
                        .nativeGlassTintedCircle(color: .primaryNavy)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingNewProjectModal) {
                newProjectSheet
            }
            .background(
                NavigationLink(
                    destination: Group {
                        if let s = selectedSessionForDetail {
                            ProjectDetailView(session: s)
                        }
                    },
                    isActive: Binding(
                        get: { selectedSessionForDetail != nil },
                        set: { if !$0 { selectedSessionForDetail = nil } }
                    )
                ) {
                    EmptyView()
                }
                .hidden()
            )
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    // MARK: - Project Card View (Matches Screenshot 5)
    @ViewBuilder
    private func projectCard(session: InspectionSession, isDark: Bool) -> some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            syncService.activeSessionId = session.id
            selectedSessionForDetail = session
        }) {
            HStack(spacing: 14) {
                // Leading Icon / Cover Thumbnail
                if let coverData = session.coverImageData, let uiImg = UIImage(data: coverData) {
                    Image(uiImage: uiImg)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 50, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(red: 0.92, green: 0.94, blue: 0.96))
                            .frame(width: 50, height: 50)
                        
                        Image(systemName: "building.2.fill")
                            .font(.system(size: 22))
                            .foregroundColor(Color.primaryNavy)
                    }
                }
                
                // Project Details
                VStack(alignment: .leading, spacing: 5) {
                    Text(session.title.isEmpty ? "Untitled Project" : session.title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .lineLimit(1)
                    
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.system(size: 11))
                            Text(formatAuditDate(session.auditDate))
                                .font(.system(size: 12))
                                .lineLimit(1)
                        }
                        
                        if session.totalPhotoCount > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "photo")
                                    .font(.system(size: 11))
                                Text("\(session.totalPhotoCount) \(session.totalPhotoCount == 1 ? "photo" : "photos")")
                                    .font(.system(size: 12))
                                    .lineLimit(1)
                            }
                        }
                        
                        if session.openCount > 0 {
                            Text("\(session.openCount) open")
                                .font(.system(size: 11, weight: .bold))
                                .lineLimit(1)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.safetyAmber.opacity(0.15))
                                .foregroundColor(Color.safetyAmber)
                                .cornerRadius(4)
                        }
                    }
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
            }
            .padding(14)
            .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button(role: .destructive) {
                syncService.deleteSession(id: session.id)
            } label: {
                Label("Delete Project", systemImage: "trash")
            }
        }
    }
    
    private func emptyFeaturePillar(icon: String, title: String, subtitle: String, color: Color, isDark: Bool) -> some View {
        VStack(spacing: 6) {
            Circle()
                .fill(color.opacity(isDark ? 0.16 : 0.12))
                .frame(width: 40, height: 40)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(color)
                )
            Text(title)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Text(subtitle)
                .font(.system(size: 10.5))
                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                .multilineTextAlignment(.center)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - New Project Sheet
    private var newProjectSheet: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        return NavigationView {
            ZStack {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Project Name")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        TextField("e.g. Austin Commercial Deck", text: $newProjectTitle)
                            .font(.system(size: 16))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            .padding(14)
                            .background(Color.adaptiveInputBackground(isDark: isDark))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                            )
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Location")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        TextField("e.g. 450 Lexington Ave, Austin, TX", text: $newProjectLocation)
                            .font(.system(size: 16))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            .padding(14)
                            .background(Color.adaptiveInputBackground(isDark: isDark))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.adaptiveInputBorder(isDark: isDark), lineWidth: 1)
                            )
                    }
                    
                    Spacer()
                    
                    Button(action: createProject) {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Create Project")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 12)
                    }
                    .disabled(newProjectTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(20)
            }
            .navigationBarTitle("New Project", displayMode: .inline)
            .navigationBarItems(
                leading: Button("Cancel") {
                    showingNewProjectModal = false
                }
                .foregroundColor(isDark ? Color.white : Color.primaryNavy)
            )
        }
    }
    
    private func createProject() {
        let created = syncService.createNewSession(
            title: newProjectTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            location: newProjectLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        showingNewProjectModal = false
        selectedSessionForDetail = created
    }
    
    private func formatAuditDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }
}
