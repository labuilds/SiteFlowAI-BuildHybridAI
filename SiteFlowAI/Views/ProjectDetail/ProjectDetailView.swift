import SwiftUI

public enum ProjectTab: String, CaseIterable, Identifiable {
    case general = "General"
    case issues = "Issues"
    case preview = "Preview"
    case share = "Share"
    
    public var id: String { rawValue }
}

public struct ProjectDetailView: View {
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var syncService = FirestoreSyncService.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    
    @State public var session: InspectionSession
    @State private var selectedTab: ProjectTab = .issues
    @State private var showingQuickShareSheet: Bool = false
    
    public init(session: InspectionSession) {
        self._session = State(initialValue: session)
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        VStack(spacing: 0) {
            // 1. Custom Top Navigation Bar (Matches Screenshots 6-13)
            HStack {
                Button(action: {
                    syncService.activeSession = session
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .frame(width: 38, height: 38)
                        .nativeGlassCircle(isDark: isDark)
                }
                
                Spacer()
                
                Text(session.title.isEmpty ? "Project" : session.title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    .lineLimit(1)
                
                Spacer()
                
                // Top-right Share button on Preview tab, otherwise balance the leading back button
                if selectedTab == .preview {
                    Button(action: {
                        ProjectPreviewTab.exportAndSharePDF(for: session)
                    }) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color.safetyAmber)
                            .frame(width: 38, height: 38)
                            .nativeGlassCircle(isDark: isDark)
                    }
                } else {
                    Color.clear
                        .frame(width: 38, height: 38)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 12)
            .background(Color.adaptiveCanvas(isDark: isDark))
            
            // 2. Segmented 4-Tab Control Bar (General | Issues | Preview | Share)
            HStack(spacing: 4) {
                ForEach(ProjectTab.allCases) { tab in
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            selectedTab = tab
                        }
                    }) {
                        Text(tab.rawValue)
                            .font(.system(size: 14, weight: selectedTab == tab ? .bold : .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                selectedTab == tab ?
                                Color.adaptiveCard(isDark: isDark) :
                                Color.clear
                            )
                            .foregroundColor(
                                selectedTab == tab ?
                                Color.adaptiveTextPrimary(isDark: isDark) :
                                Color.adaptiveTextSecondary(isDark: isDark)
                            )
                            .cornerRadius(8)
                            .shadow(
                                color: (selectedTab == tab && !isDark) ? Color.black.opacity(0.06) : Color.clear,
                                radius: 3,
                                y: 1
                            )
                    }
                }
            }
            .padding(4)
            .nativeGlassRounded(cornerRadius: 12, isDark: isDark, interactive: true)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            
            // 3. Tab Body
            ZStack {
                switch selectedTab {
                case .general:
                    ProjectGeneralTab(session: $session)
                case .issues:
                    ProjectIssuesTab(session: $session)
                case .preview:
                    ProjectPreviewTab(session: $session)
                case .share:
                    ProjectShareTab(session: $session)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea())
        .navigationBarHidden(true)
        .onAppear {
            AppNavigationState.shared.isTabBarVisible = true
        }
        .onDisappear {
            // Save state immediately back to local sync cache
            syncService.activeSession = session
        }
    }
}
