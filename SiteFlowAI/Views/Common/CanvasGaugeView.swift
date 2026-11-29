import SwiftUI

public struct CanvasGaugeView: View {
    public var progress: Double // 0.0 to 1.0
    @ObservedObject private var themeManager = ThemeManager.shared
    
    public init(progress: Double) {
        self.progress = max(0.0, min(1.0, progress))
    }
    
    public var body: some View {
        let isDark = themeManager.isDark
        let isComplete = progress >= 1.0
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        let primaryColor = isComplete ? Color.verdeCorse : primaryRed
        let secondaryColor = isComplete ? Color(red: 0.2, green: 1.0, blue: 0.6) : Color(red: 1.0, green: 0.35, blue: 0.25)
        
        ZStack {
            // 1. Ferrari Tachometer Calibrated Outer Tick Ring
            Circle()
                .stroke(
                    isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08),
                    style: StrokeStyle(lineWidth: 1.5, dash: [1.5, 4.5])
                )
                .frame(width: 68, height: 68)
            
            // 2. Recessed Carbon Track
            Circle()
                .stroke(
                    isDark ? Color(red: 0.08, green: 0.09, blue: 0.12) : Color.black.opacity(0.05),
                    lineWidth: 7.0
                )
                .frame(width: 58, height: 58)
            
            // 3. Incandescent Tachometer Progress Arc
            Circle()
                .trim(from: 0.0, to: CGFloat(progress))
                .stroke(
                    LinearGradient(
                        colors: [primaryColor, secondaryColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 7.0, lineCap: .round)
                )
                .frame(width: 58, height: 58)
                .rotationEffect(.degrees(-90))
                .shadow(color: primaryColor.opacity(isDark ? 0.65 : 0.3), radius: 8, x: 0, y: 0)
                .animation(.spring(response: 0.5, dampingFraction: 0.78), value: progress)
            
            // 4. Center High-Precision Digital Telemetry
            VStack(spacing: 0) {
                if isComplete {
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .black))
                        .foregroundColor(primaryColor)
                } else {
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 15, weight: .black, design: .monospaced))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        .tracking(-0.5)
                }
            }
        }
        .frame(width: 72, height: 72)
    }
}
