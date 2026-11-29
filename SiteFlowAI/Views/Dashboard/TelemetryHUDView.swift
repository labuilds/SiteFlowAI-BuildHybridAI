import SwiftUI

public struct TelemetryHUDView: View {
    @ObservedObject var aiManager = HybridAIManager.shared
    @ObservedObject var themeManager = ThemeManager.shared
    
    public init() {}
    
    public var body: some View {
        let isDark = themeManager.isDark
        let isDeadZone = aiManager.isOfflineModeForced
        let activeColor = isDeadZone ? Color.modenaAmber : Color.verdeCorse
        
        HStack(spacing: 8) {
            // Interactive 1-Tap Mode Toggle: Offline Local vs Cloud Hybrid
            Button(action: {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                    aiManager.isOfflineModeForced.toggle()
                }
            }) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(activeColor)
                        .frame(width: 6, height: 6)
                        .shadow(color: activeColor.opacity(0.8), radius: 3)
                    
                    Text(isDeadZone ? "Offline (Local AI)" : "Hybrid (Cloud AI)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5.5)
                .background(
                    Capsule()
                        .fill(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                        .overlay(
                            Capsule()
                                .stroke(Color.adaptiveSubtleBorder(isDark: isDark), lineWidth: 0.75)
                        )
                )
            }
            .buttonStyle(PlainButtonStyle())
            
            Spacer()
            
            // Machined Theme Toggle
            Button(action: {
                themeManager.toggleTheme()
            }) {
                Image(systemName: isDark ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                    .frame(width: 28, height: 28)
                    .background(
                        Circle()
                            .fill(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                            .overlay(
                                Circle()
                                    .stroke(Color.adaptiveSubtleBorder(isDark: isDark), lineWidth: 0.75)
                            )
                    )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.vertical, 2)
    }
}
