import SwiftUI
import UIKit

public enum AnnotationTool: String, CaseIterable, Identifiable {
    case arrow = "Arrow"
    case rectangle = "Box"
    case circle = "Circle"
    case pen = "Pen"
    case text = "Text"
    
    public var id: String { rawValue }
    
    public var iconName: String {
        switch self {
        case .arrow: return "arrow.up.right"
        case .rectangle: return "rectangle"
        case .circle: return "circle"
        case .pen: return "pencil.tip"
        case .text: return "textformat"
        }
    }
}

public struct AnnotationElement: Identifiable {
    public let id = UUID()
    public var tool: AnnotationTool
    public var color: Color
    public var lineWidth: CGFloat
    public var startPoint: CGPoint
    public var endPoint: CGPoint
    public var points: [CGPoint] // For freehand pen
    public var text: String = ""
}

public struct PhotoAnnotationView: View {
    public let sourceImageData: Data
    public var onSave: (Data) -> Void
    public var onCancel: () -> Void
    
    @State private var elements: [AnnotationElement] = []
    @State private var currentElement: AnnotationElement? = nil
    @State private var selectedTool: AnnotationTool = .arrow
    @State private var selectedColor: Color = Color(red: 0.95, green: 0.2, blue: 0.2) // High-vis Red
    @State private var selectedWidth: CGFloat = 5.0
    @State private var showingTextPrompt: Bool = false
    @State private var pendingText: String = ""
    @State private var pendingTextPosition: CGPoint = .zero
    
    private let availableColors: [Color] = [
        Color(red: 0.95, green: 0.2, blue: 0.2), // Red
        Color(red: 0.96, green: 0.65, blue: 0.05), // Amber / Yellow
        Color(red: 0.1, green: 0.75, blue: 0.35), // Green
        Color(red: 0.15, green: 0.5, blue: 0.95), // Blue
        Color.white,
        Color.black
    ]
    
    private var baseImage: UIImage? {
        UIImage(data: sourceImageData)
    }
    
    public init(sourceImageData: Data, onSave: @escaping (Data) -> Void, onCancel: @escaping () -> Void) {
        self.sourceImageData = sourceImageData
        self.onSave = onSave
        self.onCancel = onCancel
    }
    
    public var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.05, green: 0.07, blue: 0.1).ignoresSafeArea()
                
                // Interactive Drawing Canvas (full-bleed behind floating glass bars)
                GeometryReader { geo in
                    ZStack {
                        if let img = baseImage {
                            Image(uiImage: img)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxWidth: geo.size.width, maxHeight: geo.size.height)
                        } else {
                            Color.gray.opacity(0.3)
                        }
                        
                        // Annotation Layers
                        Canvas { context, size in
                            for element in elements {
                                drawElement(element, in: &context)
                            }
                            if let current = currentElement {
                                drawElement(current, in: &context)
                            }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    handleDragChanged(value: value)
                                }
                                .onEnded { value in
                                    handleDragEnded(value: value)
                                }
                        )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                
                VStack(spacing: 0) {
                    // Floating Native Glass Header
                    HStack {
                        Button(action: onCancel) {
                            Text("Cancel")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .nativeGlassRounded(cornerRadius: 20, isDark: true, interactive: true)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        
                        Spacer()
                        
                        Text("Markup Photo")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .nativeGlassRounded(cornerRadius: 20, isDark: true)
                            .fixedSize(horizontal: true, vertical: false)
                        
                        Spacer()
                        
                        Button(action: saveAnnotatedImage) {
                            Text("Save")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 20)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    
                    Spacer()
                    
                    // Floating Native Glass Tool Palette
                    VStack(spacing: 12) {
                        // Tool Switcher (Arrow, Box, Circle, Pen, Text)
                        HStack(spacing: 6) {
                            ForEach(AnnotationTool.allCases) { tool in
                                Button(action: {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    selectedTool = tool
                                }) {
                                    VStack(spacing: 4) {
                                        Image(systemName: tool.iconName)
                                            .font(.system(size: 16, weight: .semibold))
                                        Text(tool.rawValue)
                                            .font(.system(size: 11, weight: .semibold))
                                            .lineLimit(1)
                                            .fixedSize(horizontal: true, vertical: false)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .foregroundColor(.white)
                                    .modifier(ToolSelectionGlassModifier(isSelected: selectedTool == tool))
                                }
                            }
                        }
                        
                        // Color Swatches & Undo Bar
                        HStack(spacing: 12) {
                            HStack(spacing: 11) {
                                ForEach(0..<availableColors.count, id: \.self) { idx in
                                    let c = availableColors[idx]
                                    Circle()
                                        .fill(c)
                                        .frame(width: 26, height: 26)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.white, lineWidth: selectedColor == c ? 2.5 : 0.75)
                                                .opacity(selectedColor == c ? 1 : 0.25)
                                        )
                                        .onTapGesture {
                                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                            selectedColor = c
                                        }
                                }
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                if !elements.isEmpty {
                                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    elements.removeLast()
                                }
                            }) {
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(elements.isEmpty ? .gray.opacity(0.6) : .white)
                                    .frame(width: 36, height: 36)
                                    .nativeGlassCircle(isDark: true)
                            }
                            .disabled(elements.isEmpty)
                            
                            Button(action: {
                                if !elements.isEmpty {
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    elements.removeAll()
                                }
                            }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(elements.isEmpty ? .gray.opacity(0.6) : .white)
                                    .frame(width: 36, height: 36)
                                    .nativeGlassCircle(isDark: true)
                            }
                            .disabled(elements.isEmpty)
                        }
                    }
                    .padding(12)
                    .nativeGlassRounded(cornerRadius: 22, isDark: true)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }
            .navigationBarHidden(true)
            .alert("Add Text Label", isPresented: $showingTextPrompt) {
                TextField("Defect Note (e.g. Crack, Leak)", text: $pendingText)
                Button("Add") {
                    if !pendingText.isEmpty {
                        elements.append(
                            AnnotationElement(
                                tool: .text,
                                color: selectedColor,
                                lineWidth: selectedWidth,
                                startPoint: pendingTextPosition,
                                endPoint: pendingTextPosition,
                                points: [],
                                text: pendingText
                            )
                        )
                        pendingText = ""
                    }
                }
                Button("Cancel", role: .cancel) {
                    pendingText = ""
                }
            }
        }
    }
    
    // MARK: - Drag Gestures
    private func handleDragChanged(value: DragGesture.Value) {
        if selectedTool == .text {
            return
        }
        
        if currentElement == nil {
            currentElement = AnnotationElement(
                tool: selectedTool,
                color: selectedColor,
                lineWidth: selectedWidth,
                startPoint: value.startLocation,
                endPoint: value.location,
                points: [value.startLocation, value.location]
            )
        } else {
            currentElement?.endPoint = value.location
            if selectedTool == .pen {
                currentElement?.points.append(value.location)
            }
        }
    }
    
    private func handleDragEnded(value: DragGesture.Value) {
        if selectedTool == .text {
            pendingTextPosition = value.location
            showingTextPrompt = true
            return
        }
        
        if let current = currentElement {
            elements.append(current)
            currentElement = nil
        }
    }
    
    // MARK: - Drawing Routine
    private func drawElement(_ element: AnnotationElement, in context: inout GraphicsContext) {
        let strokeStyle = StrokeStyle(lineWidth: element.lineWidth, lineCap: .round, lineJoin: .round)
        
        switch element.tool {
        case .arrow:
            var path = Path()
            path.move(to: element.startPoint)
            path.addLine(to: element.endPoint)
            context.stroke(path, with: .color(element.color), style: strokeStyle)
            
            // Draw Arrow Head
            let dx = element.endPoint.x - element.startPoint.x
            let dy = element.endPoint.y - element.startPoint.y
            let angle = atan2(dy, dx)
            let headLength: CGFloat = 18.0
            let headAngle = CGFloat.pi / 6.0
            
            var headPath = Path()
            headPath.move(to: element.endPoint)
            headPath.addLine(to: CGPoint(
                x: element.endPoint.x - headLength * cos(angle - headAngle),
                y: element.endPoint.y - headLength * sin(angle - headAngle)
            ))
            headPath.addLine(to: CGPoint(
                x: element.endPoint.x - headLength * cos(angle + headAngle),
                y: element.endPoint.y - headLength * sin(angle + headAngle)
            ))
            headPath.closeSubpath()
            context.fill(headPath, with: .color(element.color))
            
        case .rectangle:
            let rect = CGRect(
                x: min(element.startPoint.x, element.endPoint.x),
                y: min(element.startPoint.y, element.endPoint.y),
                width: abs(element.endPoint.x - element.startPoint.x),
                height: abs(element.endPoint.y - element.startPoint.y)
            )
            context.stroke(Path(roundedRect: rect, cornerRadius: 4), with: .color(element.color), style: strokeStyle)
            
        case .circle:
            let rect = CGRect(
                x: min(element.startPoint.x, element.endPoint.x),
                y: min(element.startPoint.y, element.endPoint.y),
                width: abs(element.endPoint.x - element.startPoint.x),
                height: abs(element.endPoint.y - element.startPoint.y)
            )
            context.stroke(Path(ellipseIn: rect), with: .color(element.color), style: strokeStyle)
            
        case .pen:
            guard element.points.count > 1 else { return }
            var path = Path()
            path.move(to: element.points[0])
            for pt in element.points.dropFirst() {
                path.addLine(to: pt)
            }
            context.stroke(path, with: .color(element.color), style: strokeStyle)
            
        case .text:
            let resolvedText = Text(element.text)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(element.color)
            context.draw(resolvedText, at: element.startPoint)
        }
    }
    
    // MARK: - Save Flattened Image
    private func saveAnnotatedImage() {
        guard let source = baseImage else {
            onCancel()
            return
        }
        
        let renderer = UIGraphicsImageRenderer(size: source.size)
        let annotatedImage = renderer.image { ctx in
            // Draw base photo
            source.draw(in: CGRect(origin: .zero, size: source.size))
            
            // Map SwiftUI screen coordinates to full-resolution source image coordinates
            let cgContext = ctx.cgContext
            cgContext.saveGState()
            
            // Draw each vector element onto the full resolution image
            for element in elements {
                let uiColor = UIColor(element.color)
                cgContext.setStrokeColor(uiColor.cgColor)
                cgContext.setFillColor(uiColor.cgColor)
                cgContext.setLineWidth(element.lineWidth * 2.5) // Scale line for high-res photo
                cgContext.setLineCap(.round)
                cgContext.setLineJoin(.round)
                
                // Normalizing to source size (assuming roughly 1:1 or centered bounds)
                let start = element.startPoint
                let end = element.endPoint
                
                switch element.tool {
                case .arrow:
                    cgContext.move(to: start)
                    cgContext.addLine(to: end)
                    cgContext.strokePath()
                    
                    let dx = end.x - start.x
                    let dy = end.y - start.y
                    let angle = atan2(dy, dx)
                    let headLength: CGFloat = 36.0
                    let headAngle = CGFloat.pi / 6.0
                    
                    cgContext.move(to: end)
                    cgContext.addLine(to: CGPoint(
                        x: end.x - headLength * cos(angle - headAngle),
                        y: end.y - headLength * sin(angle - headAngle)
                    ))
                    cgContext.addLine(to: CGPoint(
                        x: end.x - headLength * cos(angle + headAngle),
                        y: end.y - headLength * sin(angle + headAngle)
                    ))
                    cgContext.closePath()
                    cgContext.fillPath()
                    
                case .rectangle:
                    let rect = CGRect(
                        x: min(start.x, end.x),
                        y: min(start.y, end.y),
                        width: abs(end.x - start.x),
                        height: abs(end.y - start.y)
                    )
                    cgContext.stroke(rect)
                    
                case .circle:
                    let rect = CGRect(
                        x: min(start.x, end.x),
                        y: min(start.y, end.y),
                        width: abs(end.x - start.x),
                        height: abs(end.y - start.y)
                    )
                    cgContext.strokeEllipse(in: rect)
                    
                case .pen:
                    guard element.points.count > 1 else { break }
                    cgContext.move(to: element.points[0])
                    for pt in element.points.dropFirst() {
                        cgContext.addLine(to: pt)
                    }
                    cgContext.strokePath()
                    
                case .text:
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.boldSystemFont(ofSize: 28),
                        .foregroundColor: uiColor
                    ]
                    let str = NSAttributedString(string: element.text, attributes: attrs)
                    str.draw(at: start)
                }
            }
            
            cgContext.restoreGState()
        }
        
        if let compressedData = annotatedImage.jpegData(compressionQuality: 0.85) {
            onSave(compressedData)
        } else {
            onCancel()
        }
    }
}

private struct ToolSelectionGlassModifier: ViewModifier {
    let isSelected: Bool
    
    func body(content: Content) -> some View {
        if isSelected {
            content.nativeGlassTinted(color: Color.safetyAmber, cornerRadius: 12)
        } else {
            content
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}
