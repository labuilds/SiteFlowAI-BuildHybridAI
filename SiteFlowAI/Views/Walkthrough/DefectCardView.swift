import SwiftUI

public struct DefectCardView: View {
    public let defect: DefectItem
    public var onToggleResolved: (() -> Void)? = nil
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public init(defect: DefectItem, onToggleResolved: (() -> Void)? = nil) {
        self.defect = defect
        self.onToggleResolved = onToggleResolved
    }
    
    private var severityColor: Color {
        if defect.isResolved {
            return Color.verdeCorse
        }
        let isDark = themeManager.isDark
        switch defect.severity {
        case .critical:
            return Color.adaptiveRed(isDark: isDark)
        case .high:
            return Color.modenaAmber
        case .medium, .low:
            return Color(red: 0.45, green: 0.50, blue: 0.58)
        }
    }
    
    private var tradeIcon: String {
        defect.trade.iconName
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        HStack(spacing: 0) {
            // 1. Machined Laser Accent Groove
            RoundedRectangle(cornerRadius: 2)
                .fill(
                    LinearGradient(
                        colors: [severityColor, severityColor.opacity(0.8)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 3.5)
                .padding(.vertical, 14)
                .shadow(color: severityColor.opacity(isDark ? 0.6 : 0.25), radius: 5, x: 1, y: 0)
            
            // 2. Telemetry Card Content
            VStack(alignment: .leading, spacing: 11) {
                // Top Instrumentation Row: Trade & Severity Badges + Machined Push Button
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        // Carbon Trade Tag
                        HStack(spacing: 4) {
                            Image(systemName: tradeIcon)
                                .font(.system(size: 8.5, weight: .black))
                            Text(defect.trade.rawValue.components(separatedBy: " ").first?.uppercased() ?? "TRADE")
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .tracking(0.6)
                        }
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3.5)
                        .background(isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.04))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(Color.adaptiveSubtleBorder(isDark: isDark), lineWidth: 0.5)
                        )
                        .cornerRadius(5)
                        
                        // Incandescent Severity Badge
                        Text(defect.severity == .critical ? "CRITICAL SAFETY" : defect.severity.rawValue.uppercased())
                            .font(.system(size: 9, weight: .black, design: .monospaced))
                            .foregroundColor(severityColor)
                            .tracking(0.6)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(severityColor.opacity(isDark ? 0.14 : 0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(severityColor.opacity(isDark ? 0.35 : 0.2), lineWidth: 0.6)
                            )
                            .cornerRadius(5)
                        
                        // AI Model Attribution Tag
                        HStack(spacing: 3) {
                            Image(systemName: defect.inferenceSource == .onDevice ? "bolt.fill" : (defect.inferenceSource == .cloudFallback ? "cloud.fill" : "clock.arrow.circlepath"))
                                .font(.system(size: 8, weight: .bold))
                            Text(defect.inferenceSource.displayTag)
                                .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                .tracking(0.5)
                        }
                        .foregroundColor(defect.inferenceSource.badgeColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3.5)
                        .background(defect.inferenceSource.badgeColor.opacity(isDark ? 0.14 : 0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(defect.inferenceSource.badgeColor.opacity(isDark ? 0.35 : 0.2), lineWidth: 0.5)
                        )
                        .cornerRadius(5)
                    }
                    
                    Spacer()
                    
                    // Cockpit Machined Push-Button
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onToggleResolved?()
                    }) {
                        ZStack {
                            Circle()
                                .stroke(
                                    defect.isResolved ? Color.verdeCorse : Color.adaptiveSubtleBorder(isDark: isDark),
                                    lineWidth: 1.5
                                )
                                .frame(width: 24, height: 24)
                            
                            if defect.isResolved {
                                Circle()
                                    .fill(Color.verdeCorse)
                                    .frame(width: 24, height: 24)
                                    .shadow(color: Color.verdeCorse.opacity(isDark ? 0.6 : 0.3), radius: 6)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundColor(.black)
                            }
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                // Defect Title
                Text(defect.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(defect.isResolved ? Color.adaptiveTextSecondary(isDark: isDark) : Color.adaptiveTextPrimary(isDark: isDark))
                    .strikethrough(defect.isResolved, color: Color.adaptiveTextSecondary(isDark: isDark))
                    .fixedSize(horizontal: false, vertical: true)
                
                // Location Pin
                HStack(spacing: 4) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 10))
                        .foregroundColor(primaryRed)
                    Text(defect.location)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                }
                
                // If Critical Safety and Unresolved: Crisp 1-Line Immediate Directive
                if defect.severity == .critical && !defect.isResolved {
                    HStack(spacing: 5) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(primaryRed)
                        Text(defect.recommendedAction)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(primaryRed.opacity(0.95))
                            .lineLimit(2)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .padding(.vertical, 12)
        }
        .glassCard(cornerRadius: 14)
    }
}
