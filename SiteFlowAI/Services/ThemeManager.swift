import SwiftUI

public enum AppTheme: String, CaseIterable, Identifiable {
    case light = "Light"
    case dark = "Dark"
    case system = "System"
    
    public var id: String { rawValue }
}

@MainActor
public final class ThemeManager: ObservableObject {
    public static let shared = ThemeManager()
    
    @Published public var selectedTheme: AppTheme = .system
    
    public var isDark: Bool {
        switch selectedTheme {
        case .light: return false
        case .dark: return true
        case .system:
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                return windowScene.traitCollection.userInterfaceStyle == .dark
            }
            return UITraitCollection.current.userInterfaceStyle == .dark
        }
    }
    
    public func isDarkMode(for scheme: ColorScheme? = nil) -> Bool {
        switch selectedTheme {
        case .light: return false
        case .dark: return true
        case .system:
            if let scheme = scheme {
                return scheme == .dark
            }
            return isDark
        }
    }
    
    private init() {
        if let stored = UserDefaults.standard.string(forKey: "app_color_theme"),
           let theme = AppTheme(rawValue: stored) {
            self.selectedTheme = theme
        } else {
            // Default to system to respect the user's Dark / Light mode setting
            self.selectedTheme = .system
        }
    }
    
    public var colorScheme: ColorScheme? {
        switch selectedTheme {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
    
    public func toggleTheme() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            let next: AppTheme = isDark ? .light : .dark
            self.selectedTheme = next
            UserDefaults.standard.set(next.rawValue, forKey: "app_color_theme")
        }
    }
}

public extension Color {
    // Brand Distinctive Palette: Architectural Slate + Safety Amber
    static let safetyAmber = Color(red: 0.85, green: 0.47, blue: 0.02) // #D97706
    static let safetyAmberBright = Color(red: 0.96, green: 0.62, blue: 0.04) // #F59E0B
    static let safetyAmberSoft = Color(red: 0.99, green: 0.95, blue: 0.88) // #FEF3C7
    
    // Primary Action Navy / Deep Slate
    static let primaryNavy = Color(red: 0.06, green: 0.09, blue: 0.16) // #0F172A
    static let primaryNavyLight = Color(red: 0.12, green: 0.16, blue: 0.23) // #1E293B
    
    // Status Accents
    static let statusRed = Color(red: 0.86, green: 0.15, blue: 0.15) // #DC2626
    static let statusGreen = Color(red: 0.09, green: 0.64, blue: 0.29) // #16A34A
    static let statusBlue = Color(red: 0.15, green: 0.39, blue: 0.92) // #2563EB
    static let verdeCorse = Color(red: 0.0, green: 0.85, blue: 0.45)
    static let modenaAmber = Color(red: 0.96, green: 0.62, blue: 0.04)
    
    // Adaptive Theme Helpers
    static func adaptiveCanvas(isDark: Bool) -> Color {
        isDark ? Color(red: 0.04, green: 0.06, blue: 0.09) : Color(red: 0.97, green: 0.98, blue: 0.99)
    }
    
    static func adaptiveCard(isDark: Bool) -> Color {
        isDark ? Color(red: 0.09, green: 0.12, blue: 0.18) : Color.white
    }
    
    static func adaptiveCardSurface(isDark: Bool) -> Color {
        isDark ? Color(red: 0.09, green: 0.12, blue: 0.18) : Color.white
    }
    
    static func adaptiveCardBorder(isDark: Bool) -> Color {
        isDark ? Color.white.opacity(0.10) : Color(red: 0.90, green: 0.92, blue: 0.94)
    }
    
    static func adaptiveSubtleBorder(isDark: Bool) -> Color {
        isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }
    
    static func adaptiveTextPrimary(isDark: Bool) -> Color {
        isDark ? Color(red: 0.98, green: 0.98, blue: 0.99) : Color(red: 0.06, green: 0.09, blue: 0.16)
    }
    
    static func adaptiveTextSecondary(isDark: Bool) -> Color {
        isDark ? Color(red: 0.65, green: 0.70, blue: 0.78) : Color(red: 0.39, green: 0.45, blue: 0.55)
    }
    
    static func adaptiveInputBackground(isDark: Bool) -> Color {
        isDark ? Color(red: 0.09, green: 0.12, blue: 0.18) : Color.white
    }
    
    static func adaptiveInputBorder(isDark: Bool) -> Color {
        isDark ? Color.white.opacity(0.14) : Color(red: 0.88, green: 0.90, blue: 0.93)
    }
    
    static func adaptiveIconTint(isDark: Bool) -> Color {
        isDark ? Color.safetyAmberBright : Color.safetyAmber
    }
    
    // ColorScheme Overload Helpers for Legacy Views
    static func adaptiveRed(for scheme: ColorScheme) -> Color {
        adaptiveRed(isDark: scheme == .dark)
    }
    static func adaptiveCanvas(for scheme: ColorScheme) -> Color {
        adaptiveCanvas(isDark: scheme == .dark)
    }
    static func adaptiveCard(for scheme: ColorScheme) -> Color {
        adaptiveCard(isDark: scheme == .dark)
    }
    static func adaptiveTextPrimary(for scheme: ColorScheme) -> Color {
        adaptiveTextPrimary(isDark: scheme == .dark)
    }
    static func adaptiveTextSecondary(for scheme: ColorScheme) -> Color {
        adaptiveTextSecondary(isDark: scheme == .dark)
    }
    
    static func adaptiveAmber(isDark: Bool) -> Color {
        isDark ? safetyAmberBright : safetyAmber
    }
    
    static func adaptiveRed(isDark: Bool) -> Color {
        statusRed
    }
}
