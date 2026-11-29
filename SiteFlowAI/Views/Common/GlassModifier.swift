import SwiftUI
import UIKit

public struct GlassCardModifier: ViewModifier {
    @ObservedObject private var themeManager = ThemeManager.shared
    public var cornerRadius: CGFloat = 18
    public var glowColor: Color = Color.clear
    public var glowRadius: CGFloat = 0
    
    public func body(content: Content) -> some View {
        let isDark = themeManager.isDark
        
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(isDark ? Color.adaptiveCardSurface(isDark: true).opacity(0.92) : Color.white)
                    .background(isDark ? AnyShapeStyle(.ultraThinMaterial) : AnyShapeStyle(Color.white))
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: isDark ? [
                                        Color.white.opacity(0.22),
                                        Color.white.opacity(0.06),
                                        Color.clear
                                    ] : [
                                        Color.black.opacity(0.08),
                                        Color.black.opacity(0.03),
                                        Color.clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.75
                            )
                    )
            )
            .shadow(
                color: isDark
                    ? (glowRadius > 0 ? glowColor.opacity(0.4) : Color.black.opacity(0.65))
                    : Color(red: 0.05, green: 0.1, blue: 0.2).opacity(0.05),
                radius: isDark ? (glowRadius > 0 ? glowRadius : 12) : 12,
                x: 0,
                y: isDark ? 6 : 4
            )
    }
}

public extension View {
    func glassCard(cornerRadius: CGFloat = 18, glowColor: Color = Color.clear, glowRadius: CGFloat = 0) -> some View {
        self.modifier(GlassCardModifier(cornerRadius: cornerRadius, glowColor: glowColor, glowRadius: glowRadius))
    }
    
    func dismissKeyboardSupport() -> some View {
        self.modifier(KeyboardDismissModifier())
    }
    
    @ViewBuilder
    func nativeGlassCircle(isDark: Bool) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(Color.clear)
                .glassEffect(.regular.interactive(), in: .circle)
        } else {
            self
                .background(Circle().fill(Color.adaptiveCard(isDark: isDark)))
                .shadow(color: Color.black.opacity(0.06), radius: 3, y: 1)
        }
    }
    
    @ViewBuilder
    func nativeGlassRounded(cornerRadius: CGFloat = 14, isDark: Bool, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(Color.clear)
                .glassEffect(interactive ? .regular.interactive() : .regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background(Color.adaptiveCard(isDark: isDark))
                .cornerRadius(cornerRadius)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.adaptiveCardBorder(isDark: isDark), lineWidth: 1)
                )
        }
    }
    
    @ViewBuilder
    func nativeGlassTinted(color: Color, cornerRadius: CGFloat = 12) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(color.opacity(0.82))
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .glassEffect(.regular.tint(color).interactive(), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        } else {
            self
                .background(color)
                .cornerRadius(cornerRadius)
        }
    }
    
    @ViewBuilder
    func nativeGlassTintedCircle(color: Color) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(color.opacity(0.85))
                .clipShape(Circle())
                .glassEffect(.regular.tint(color).interactive(), in: .circle)
        } else {
            self
                .background(Circle().fill(color))
                .shadow(color: Color.black.opacity(0.3), radius: 8, y: 4)
        }
    }
}

public func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

public struct KeyboardDismissModifier: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .simultaneousGesture(
                TapGesture().onEnded {
                    hideKeyboard()
                }
            )
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
    }
}

// Re-enable native iOS left-edge swipe-back gesture on views that hide the navigation bar
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    open override func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        return viewControllers.count > 1
    }
}
