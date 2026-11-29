import SwiftUI

public enum AppTab: String, CaseIterable {
    case walkthrough = "Walk"
    case sites = "Sites"
}

public struct FloatingNavbar: View {
    @Binding public var selectedTab: AppTab
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public init(selectedTab: Binding<AppTab>) {
        self._selectedTab = selectedTab
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        
        HStack(spacing: 4) {
            // Tab 1: Walk
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    selectedTab = .walkthrough
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "figure.walk")
                        .font(.system(size: 13, weight: .bold))
                    Text("Walk")
                        .font(.system(size: 12.5, weight: .bold))
                }
                .foregroundColor(selectedTab == .walkthrough ? (isDark ? .white : Color(red: 0.05, green: 0.08, blue: 0.14)) : Color.adaptiveTextSecondary(isDark: isDark))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    selectedTab == .walkthrough
                        ? (isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        : Color.clear
                )
                .clipShape(Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(PlainButtonStyle())
            
            // Tab 2: Sites
            Button(action: {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    selectedTab = .sites
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "building.2.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text("Sites")
                        .font(.system(size: 12.5, weight: .bold))
                }
                .foregroundColor(selectedTab == .sites ? (isDark ? .white : Color(red: 0.05, green: 0.08, blue: 0.14)) : Color.adaptiveTextSecondary(isDark: isDark))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    selectedTab == .sites
                        ? (isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                        : Color.clear
                )
                .clipShape(Capsule())
                .contentShape(Capsule())
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(4)
        .background(
            ZStack {
                Capsule()
                    .fill(isDark ? Color(red: 0.045, green: 0.052, blue: 0.068).opacity(0.92) : Color.white.opacity(0.92))
                    .background(isDark ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(Color.white))
                    .clipShape(Capsule())
                
                Capsule()
                    .stroke(
                        LinearGradient(
                            colors: isDark ? [
                                Color.white.opacity(0.24),
                                Color.white.opacity(0.05)
                            ] : [
                                Color.black.opacity(0.08),
                                Color.black.opacity(0.02)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
            }
        )
        .shadow(
            color: Color.black.opacity(isDark ? 0.4 : 0.08),
            radius: 16,
            x: 0,
            y: 6
        )
    }
}
