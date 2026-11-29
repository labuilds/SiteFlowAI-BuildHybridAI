import SwiftUI

public struct WalkthroughView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var syncService = FirestoreSyncService.shared
    @ObservedObject var aiManager = HybridAIManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public var onOpenCapture: (() -> Void)? = nil
    @State private var selectedTrade: TradeCategory? = nil
    
    public init(onOpenCapture: (() -> Void)? = nil) {
        self.onOpenCapture = onOpenCapture
    }
    
    public var currentSession: InspectionSession {
        syncService.activeSession ?? InspectionSession(
            title: "Commercial Tower",
            siteLocation: "450 Lexington Ave"
        )
    }
    
    public var filteredDefects: [DefectItem] {
        if let trade = selectedTrade {
            return currentSession.defects.filter { $0.trade == trade }
        }
        return currentSession.defects
    }
    
    public var clearanceProgress: Double {
        guard !currentSession.defects.isEmpty else { return 1.0 }
        let resolved = currentSession.defects.filter { $0.isResolved }.count
        return Double(resolved) / Double(currentSession.defects.count)
    }
    
    public var openCount: Int {
        currentSession.defects.filter { !$0.isResolved }.count
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        NavigationView {
            ZStack(alignment: .top) {
                // Background Canvas
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                // 1. Scrollable Feed (Passes gracefully underneath top & bottom floating navbars)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        // Cockpit Clearance Centerpiece
                        HStack(spacing: 16) {
                            CanvasGaugeView(progress: clearanceProgress)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text(clearanceProgress == 1.0 ? "Site 100% Cleared" : "\(openCount) Snags Open")
                                    .font(.system(size: 19, weight: .bold, design: .default))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                
                                HStack(spacing: 12) {
                                    if currentSession.criticalCount > 0 {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(primaryRed)
                                                .frame(width: 6, height: 6)
                                                .shadow(color: primaryRed.opacity(isDark ? 0.8 : 0.4), radius: 3)
                                            Text("\(currentSession.criticalCount) Critical")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(primaryRed)
                                        }
                                    }
                                    
                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                            .frame(width: 6, height: 6)
                                        Text("\(currentSession.defects.count) Total")
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    }
                                }
                            }
                            
                            Spacer()
                        }
                        .padding(16)
                        .glassCard(cornerRadius: 18)
                        .padding(.horizontal, 20)
                        .padding(.top, 104) // Rest cleanly below compact top navbar
                        
                        // Trade Filter Chips (Sleek Linear Style)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                tradeChip(
                                    title: "All",
                                    count: currentSession.defects.count,
                                    isSelected: selectedTrade == nil
                                ) {
                                    selectedTrade = nil
                                }
                                
                                ForEach(TradeCategory.allCases, id: \.self) { trade in
                                    let count = currentSession.defects.filter { $0.trade == trade }.count
                                    if count > 0 || selectedTrade == trade {
                                        let name = trade.rawValue.components(separatedBy: " ").first?.capitalized ?? "Trade"
                                        tradeChip(
                                            title: name,
                                            count: count,
                                            isSelected: selectedTrade == trade
                                        ) {
                                            selectedTrade = trade
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        
                        // Defect Cards Feed
                        if filteredDefects.isEmpty {
                            VStack(spacing: 12) {
                                Spacer(minLength: 40)
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.system(size: 44))
                                    .foregroundColor(Color(red: 0.06, green: 0.76, blue: 0.49))
                                Text("No Open Snags")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                Spacer(minLength: 40)
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(filteredDefects) { defect in
                                    DefectCardView(defect: defect) {
                                        toggleDefect(defect)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 130) // Generous breathing room above bottom floating dock
                        }
                    }
                }
                
                // 2. Floating Top Glass Navbar
                VStack(spacing: 8) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(currentSession.title.components(separatedBy: " — ").first ?? currentSession.title)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            
                            Text(currentSession.siteLocation)
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        }
                        
                        Spacer()
                        
                        NavigationLink(destination: MasterReportView(session: currentSession)) {
                            HStack(spacing: 5) {
                                Image(systemName: "doc.text")
                                    .font(.system(size: 11, weight: .bold))
                                Text("Report")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(isDark ? Color.white.opacity(0.08) : Color.white)
                                    .overlay(
                                        Capsule()
                                            .stroke(
                                                LinearGradient(
                                                    colors: isDark ? [Color.white.opacity(0.25), Color.white.opacity(0.05)] : [Color.black.opacity(0.1), Color.black.opacity(0.02)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                ),
                                                lineWidth: 0.75
                                            )
                                    )
                                    .shadow(color: Color.black.opacity(isDark ? 0.35 : 0.04), radius: 6, y: 2)
                            )
                        }
                    }
                    
                    // Hardware Cockpit Telemetry
                    TelemetryHUDView()
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)
                .background(
                    (isDark ? Color.adaptiveCanvas(isDark: true).opacity(0.85) : Color.adaptiveCanvas(isDark: false).opacity(0.88))
                        .background(.ultraThinMaterial)
                        .ignoresSafeArea(edges: .top)
                )
                .overlay(
                    Rectangle()
                        .frame(height: 0.5)
                        .foregroundColor(Color.adaptiveSubtleBorder(isDark: isDark)),
                    alignment: .bottom
                )
            }
            .navigationBarHidden(true)
        }
    }
    
    private func tradeChip(title: String, count: Int, isSelected: Bool, action: @escaping () -> Void) -> some View {
        let isDark = themeManager.isDark
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        return Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                
                Text("\(count)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? .white.opacity(0.85) : Color.adaptiveTextSecondary(isDark: isDark))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill(isSelected ? Color.white.opacity(0.2) : (isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06)))
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(isSelected ? primaryRed : (isDark ? Color.white.opacity(0.05) : Color.white))
            )
            .overlay(
                Capsule()
                    .stroke(
                        isSelected ? Color.clear : Color.adaptiveSubtleBorder(isDark: isDark),
                        lineWidth: 0.8
                    )
            )
            .foregroundColor(isSelected ? .white : Color.adaptiveTextPrimary(isDark: isDark))
            .shadow(color: isSelected ? primaryRed.opacity(0.3) : Color.clear, radius: 6, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func toggleDefect(_ defect: DefectItem) {
        if let idx = currentSession.defects.firstIndex(where: { $0.id == defect.id }) {
            var updated = currentSession
            updated.defects[idx].isResolved.toggle()
            syncService.activeSession = updated
        }
    }
}
