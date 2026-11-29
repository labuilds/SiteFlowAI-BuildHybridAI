import SwiftUI
import UIKit

public struct SignaturePadView: View {
    public var onSave: (Data) -> Void
    public var onCancel: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    
    @State private var lines: [[CGPoint]] = []
    @State private var currentLine: [CGPoint] = []
    
    public init(onSave: @escaping (Data) -> Void, onCancel: @escaping () -> Void) {
        self.onSave = onSave
        self.onCancel = onCancel
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        let strokeColor = isDark ? Color.white : Color.primaryNavy
        
        NavigationView {
            ZStack {
                Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
                
                VStack(spacing: 20) {
                    // Top Navigation Header
                    HStack {
                        Button("Cancel", action: onCancel)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(isDark ? Color.white.opacity(0.8) : Color.primaryNavy)
                        
                        Spacer()
                        
                        Text("Auditor Signature")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                        
                        Spacer()
                        
                        Button("Save") {
                            saveSignature()
                        }
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background((lines.isEmpty && currentLine.isEmpty) ? Color.gray : Color.safetyAmber)
                        .cornerRadius(8)
                        .disabled(lines.isEmpty && currentLine.isEmpty)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    
                    // Instructions & Clear Action Bar
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: "signature")
                                .font(.system(size: 14))
                                .foregroundColor(Color.safetyAmber)
                            Text("Sign within the designated box below")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            lines.removeAll()
                            currentLine.removeAll()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 11, weight: .semibold))
                                Text("Clear")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundColor(Color.statusRed)
                        }
                        .disabled(lines.isEmpty && currentLine.isEmpty)
                        .opacity((lines.isEmpty && currentLine.isEmpty) ? 0.4 : 1.0)
                    }
                    .padding(.horizontal, 20)
                    
                    // MARK: - The Official Signature Box
                    VStack(alignment: .leading, spacing: 0) {
                        // Box Header Tab
                        HStack {
                            Text("OFFICIAL CERTIFICATION SIGNATURE BOX")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                                .tracking(0.6)
                            Spacer()
                            Text(lines.isEmpty && currentLine.isEmpty ? "AWAITING SIGNATURE" : "SIGNED")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(lines.isEmpty && currentLine.isEmpty ? Color.gray.opacity(0.18) : Color.statusGreen.opacity(0.2))
                                .foregroundColor(lines.isEmpty && currentLine.isEmpty ? Color.gray : Color.statusGreen)
                                .cornerRadius(4)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(isDark ? Color.white.opacity(0.04) : Color(red: 0.95, green: 0.96, blue: 0.98))
                        
                        Divider()
                            .background(Color.adaptiveCardBorder(isDark: isDark))
                        
                        // Drawing Surface
                        ZStack(alignment: .bottomLeading) {
                            Color.adaptiveCard(isDark: isDark)
                            
                            // Watermark / Helper when empty
                            if lines.isEmpty && currentLine.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "hand.draw")
                                        .font(.system(size: 32))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.35))
                                    Text("Sign with your finger or stylus")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.45))
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                            
                            // Signature Baseline Guideline
                            HStack(alignment: .bottom, spacing: 8) {
                                Text("X")
                                    .font(.system(size: 20, weight: .bold, design: .serif))
                                    .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                
                                Rectangle()
                                    .fill(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.25))
                                    .frame(height: 1.5)
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                            
                            // Canvas
                            Canvas { context, size in
                                let strokeStyle = StrokeStyle(lineWidth: 3.0, lineCap: .round, lineJoin: .round)
                                for line in lines {
                                    guard line.count > 1 else { continue }
                                    var path = Path()
                                    path.move(to: line[0])
                                    for pt in line.dropFirst() {
                                        path.addLine(to: pt)
                                    }
                                    context.stroke(path, with: .color(strokeColor), style: strokeStyle)
                                }
                                
                                if currentLine.count > 1 {
                                    var path = Path()
                                    path.move(to: currentLine[0])
                                    for pt in currentLine.dropFirst() {
                                        path.addLine(to: pt)
                                    }
                                    context.stroke(path, with: .color(strokeColor), style: strokeStyle)
                                }
                            }
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        currentLine.append(value.location)
                                    }
                                    .onEnded { _ in
                                        if !currentLine.isEmpty {
                                            lines.append(currentLine)
                                            currentLine = []
                                        }
                                    }
                            )
                        }
                        .frame(height: 220)
                    }
                    .background(Color.adaptiveCard(isDark: isDark))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(
                                (lines.isEmpty && currentLine.isEmpty)
                                    ? Color.adaptiveCardBorder(isDark: isDark)
                                    : Color.safetyAmber.opacity(0.8),
                                lineWidth: (lines.isEmpty && currentLine.isEmpty) ? 1.5 : 2.0
                            )
                    )
                    .shadow(color: Color.black.opacity(isDark ? 0.3 : 0.06), radius: 8, y: 3)
                    .padding(.horizontal, 20)
                    
                    // Compliance Notice
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Color.statusGreen)
                        Text("By applying your signature above, you certify under construction field protocol that you inspected the designated worksite and recorded factual observations.")
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                            .lineSpacing(2)
                    }
                    .padding(.horizontal, 22)
                    
                    Spacer()
                    
                    // Bottom Affirmation Button
                    Button(action: saveSignature) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Confirm & Apply Signature")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background((lines.isEmpty && currentLine.isEmpty) ? Color.gray.opacity(0.3) : Color.safetyAmber)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)
                    }
                    .disabled(lines.isEmpty && currentLine.isEmpty)
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    private func saveSignature() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        
        let size = CGSize(width: 400, height: 220)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cgContext = ctx.cgContext
            // Always export crisp dark navy/black ink for PDF & official reports
            cgContext.setStrokeColor(UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0).cgColor)
            cgContext.setLineWidth(3.5)
            cgContext.setLineCap(.round)
            cgContext.setLineJoin(.round)
            
            for line in lines {
                guard line.count > 1 else { continue }
                cgContext.move(to: line[0])
                for pt in line.dropFirst() {
                    cgContext.addLine(to: pt)
                }
                cgContext.strokePath()
            }
        }
        
        if let pngData = image.pngData() {
            onSave(pngData)
        } else {
            onCancel()
        }
    }
}
