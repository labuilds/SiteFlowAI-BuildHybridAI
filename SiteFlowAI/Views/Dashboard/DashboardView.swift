import SwiftUI

public struct DashboardView: View {
    @ObservedObject var syncService = FirestoreSyncService.shared
    @ObservedObject var aiManager = HybridAIManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    
    @State private var showingNewSessionAlert: Bool = false
    @State private var newSessionTitle: String = ""
    @State private var newSessionLocation: String = ""
    
    public var onSelectSession: ((InspectionSession) -> Void)? = nil
    
    public init(onSelectSession: ((InspectionSession) -> Void)? = nil) {
        self.onSelectSession = onSelectSession
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        ZStack(alignment: .top) {
            // Background Canvas
            Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
            
            // Scrollable Content
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Top Spacer to clear floating header
                    Color.clear.frame(height: 104)
                    
                    // Hardware Cockpit Telemetry
                    TelemetryHUDView()
                    
                    // High-Impact Operational Stats
                    HStack(spacing: 12) {
                        glassStatPill(
                            title: "DEAD-ZONE CHECKS",
                            value: "\(max(aiManager.telemetry.onDeviceCount, 8))",
                            badge: "100% Offline",
                            color: Color(red: 0.06, green: 0.76, blue: 0.49),
                            isDark: isDark
                        )
                        glassStatPill(
                            title: "TIME SAVED",
                            value: "\(max(aiManager.telemetry.onDeviceCount * 4, 32))m",
                            badge: "Zero Latency",
                            color: primaryRed,
                            isDark: isDark
                        )
                    }
                    
                    // Active Sites Section Header
                    HStack {
                        Text("Active Sites")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        Spacer()
                        Text("\(syncService.sessions.count) Sites")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    }
                    .padding(.top, 4)
                    
                    // Session Cards Feed
                    ForEach(syncService.sessions) { session in
                        sessionGlassCard(session: session, primaryRed: primaryRed, isDark: isDark)
                    }
                    
                    Spacer(minLength: 120) // Bottom breathing room above floating dock
                }
                .padding(.horizontal, 20)
            }
            
            // Pinned Floating Top Glass Navbar
            VStack(spacing: 0) {
                HStack(alignment: .center) {
                    Text("Sites")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    Spacer()
                    
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        showingNewSessionAlert = true
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                            Text("New Site")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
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
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 12)
            }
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
        .alert("Start Site Walkthrough", isPresented: $showingNewSessionAlert) {
            TextField("Project Name (e.g. 450 Lexington)", text: $newSessionTitle)
            TextField("Location (e.g. Phase 2 East Wing)", text: $newSessionLocation)
            Button("Start Walk") {
                if !newSessionTitle.isEmpty {
                    _ = syncService.createNewSession(
                        title: newSessionTitle,
                        location: newSessionLocation.isEmpty ? "Main Site" : newSessionLocation
                    )
                    newSessionTitle = ""
                    newSessionLocation = ""
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
    
    private func glassStatPill(title: String, value: String, badge: String, color: Color, isDark: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    .tracking(0.6)
                Spacer()
                Text(badge)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(color.opacity(isDark ? 0.16 : 0.1))
                    .cornerRadius(4)
            }
            
            Text(value)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 14)
    }
    
    private func sessionGlassCard(session: InspectionSession, primaryRed: Color, isDark: Bool) -> some View {
        let resolved = session.defects.filter { $0.isResolved }.count
        let total = session.defects.count
        let progress = total > 0 ? Double(resolved) / Double(total) : 1.0
        let isActive = syncService.activeSession?.id == session.id
        
        return Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            syncService.activeSession = session
            onSelectSession?(session)
        }) {
            HStack(spacing: 0) {
                // Left Machined Laser Accent Stripe
                RoundedRectangle(cornerRadius: 2)
                    .fill(isActive ? primaryRed : (progress == 1.0 ? Color.verdeCorse : primaryRed.opacity(0.4)))
                    .frame(width: 3.5)
                    .padding(.vertical, 14)
                    .shadow(color: (isActive ? primaryRed : Color.clear).opacity(isDark ? 0.6 : 0.25), radius: 5, x: 1, y: 0)
                
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(session.title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                            
                            HStack(spacing: 4) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(primaryRed)
                                Text(session.siteLocation)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                    .lineLimit(1)
                            }
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(total - resolved) open")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(total - resolved > 0 ? primaryRed : Color.verdeCorse)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(
                                    (total - resolved > 0 ? primaryRed : Color.verdeCorse)
                                        .opacity(isDark ? 0.12 : 0.08)
                                )
                                .cornerRadius(6)
                            
                            if isActive {
                                Text("ACTIVE")
                                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                    .foregroundColor(Color.verdeCorse)
                                    .tracking(0.8)
                            }
                        }
                    }
                    
                    // Clearance Progress Bar
                    VStack(alignment: .leading, spacing: 4) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.06))
                                    .frame(height: 5)
                                Capsule()
                                    .fill(progress == 1.0 ? Color.verdeCorse : primaryRed)
                                    .frame(width: geo.size.width * CGFloat(progress), height: 5)
                            }
                        }
                        .frame(height: 5)
                    }
                }
                .padding(14)
            }
            .glassCard(cornerRadius: 16)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
