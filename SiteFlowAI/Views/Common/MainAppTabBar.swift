import SwiftUI

public enum MainAppTab: String, CaseIterable, Identifiable {
    case projects = "Projects"
    case settings = "Settings"
    
    public var id: String { rawValue }
    
    public var iconName: String {
        switch self {
        case .projects: return "folder.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

public struct MainAppTabBar: View {
    @Binding public var selectedTab: MainAppTab
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public init(selectedTab: Binding<MainAppTab>) {
        self._selectedTab = selectedTab
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        
        HStack(spacing: 8) {
            ForEach(MainAppTab.allCases) { tab in
                let isSelected = selectedTab == tab
                
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selectedTab = tab
                    }
                }) {
                    VStack(spacing: 3) {
                        Image(systemName: tab.iconName)
                            .font(.system(size: 18, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? (isDark ? Color.safetyAmberBright : Color.safetyAmber) : Color.adaptiveTextSecondary(isDark: isDark))
                        
                        Text(tab.rawValue)
                            .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? (isDark ? Color.safetyAmberBright : Color.safetyAmber) : Color.adaptiveTextSecondary(isDark: isDark))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        isSelected ?
                        (isDark ? Color.white.opacity(0.12) : Color(red: 0.90, green: 0.93, blue: 0.96)) :
                        Color.clear
                    )
                    .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(width: 210)
        .background {
            if #available(iOS 26.0, *) {
                Capsule()
                    .fill(.clear)
                    .glassEffect(.regular.interactive(), in: .capsule)
            } else {
                ZStack {
                    Capsule().fill(.ultraThinMaterial)
                    Capsule().fill(Color.adaptiveCard(isDark: isDark).opacity(isDark ? 0.52 : 0.62))
                }
                .overlay(
                    Capsule()
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(isDark ? 0.35 : 0.08), radius: 12, y: 5)
            }
        }
    }
}
