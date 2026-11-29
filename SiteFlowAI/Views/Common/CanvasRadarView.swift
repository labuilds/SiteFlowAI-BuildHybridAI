import SwiftUI

public struct CanvasRadarView: View {
    public var isRecording: Bool
    @State private var phase: Double = 0.0
    
    private let primaryRed = Color(red: 1.0, green: 0.165, blue: 0.227)
    
    public init(isRecording: Bool) {
        self.isRecording = isRecording
    }
    
    public var body: some View {
        TimelineView(.animation(minimumInterval: 0.03)) { timeline in
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let maxRadius = min(size.width, size.height) / 2
                
                // Draw Concentric Radar Rings
                let ringCount = 3
                for i in 1...ringCount {
                    let baseRadius = (maxRadius / CGFloat(ringCount)) * CGFloat(i)
                    let pulseOffset = isRecording ? (CGFloat(sin(timeline.date.timeIntervalSinceReferenceDate * 3.5 + Double(i))) * 4.0) : 0.0
                    let currentRadius = baseRadius + pulseOffset
                    
                    var path = Path()
                    path.addArc(
                        center: center,
                        radius: currentRadius,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360),
                        clockwise: false
                    )
                    
                    let opacity = isRecording ? (0.35 - (Double(i) * 0.08)) : 0.08
                    context.stroke(
                        path,
                        with: .color(primaryRed.opacity(opacity)),
                        lineWidth: isRecording ? 1.5 : 0.75
                    )
                }
                
                // Sweep indicator when recording
                if isRecording {
                    let angle = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.0) * .pi
                    var sweepPath = Path()
                    sweepPath.move(to: center)
                    sweepPath.addLine(to: CGPoint(
                        x: center.x + cos(CGFloat(angle)) * maxRadius,
                        y: center.y + sin(CGFloat(angle)) * maxRadius
                    ))
                    context.stroke(
                        sweepPath,
                        with: .linearGradient(
                            Gradient(colors: [primaryRed.opacity(0.6), .clear]),
                            startPoint: center,
                            endPoint: CGPoint(
                                x: center.x + cos(CGFloat(angle)) * maxRadius,
                                y: center.y + sin(CGFloat(angle)) * maxRadius
                            )
                        ),
                        lineWidth: 1.5
                    )
                }
            }
        }
        .frame(width: 140, height: 140)
    }
}
