import SwiftUI

public struct OnboardingSlide: Identifiable {
    public let id = UUID()
    public let badge: String
    public let iconName: String
    public let title: String
    public let description: String
    public let highlightMetric: String
}

public struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentStep: Int = 0
    
    private let primaryRed = Color(red: 1.0, green: 0.165, blue: 0.227)
    
    private let slides: [OnboardingSlide] = [
        OnboardingSlide(
            badge: "01 // RESILIENCE",
            iconName: "antenna.radiowaves.left.and.right.slash",
            title: "Dead Zones Are Real",
            description: "Subterranean basements, elevator shafts, and raw concrete high-rises have zero bars. SiteFlow runs 100% on-device AI locally at zero marginal cost.",
            highlightMetric: "0ms Network Lag"
        ),
        OnboardingSlide(
            badge: "02 // ERGONOMICS",
            iconName: "mic.fill",
            title: "Hands-Free Field Radar",
            description: "Typing on screens with dusty work gloves is painful. Just point your camera, dictate for 4 seconds, and local AI extracts structured defect tags.",
            highlightMetric: "Glove-Friendly UX"
        ),
        OnboardingSlide(
            badge: "03 // SYNTHESIS",
            iconName: "sparkles",
            title: "1-Click Cloud Closeout",
            description: "Back at the trailer, Cloud Gemini synthesizes all field observations into an executive report with cross-trade conflict detection and certified PDF export.",
            highlightMetric: "Subcontractor Dispatch"
        )
    ]
    
    public init(isPresented: Binding<Bool>) {
        self._isPresented = isPresented
    }
    
    public var body: some View {
        ZStack {
            // Obsidian Base
            Color.black.ignoresSafeArea()
            
            // Atmospheric Crimson Ambient Blur Spot
            Circle()
                .fill(primaryRed.opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: currentStep == 0 ? -80 : (currentStep == 1 ? 80 : 0), y: -160)
                .animation(.easeInOut(duration: 0.8), value: currentStep)
            
            VStack(spacing: 24) {
                // Top Brand Mark
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(primaryRed)
                            .frame(width: 8, height: 8)
                        Text("SITEFLOW AI")
                            .font(.system(size: 13, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .tracking(2)
                    }
                    Spacer()
                    Button("SKIP") {
                        completeOnboarding()
                    }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.5))
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                
                // Swipable Glass Cards
                TabView(selection: $currentStep) {
                    ForEach(0..<slides.count, id: \.self) { index in
                        let slide = slides[index]
                        VStack(alignment: .leading, spacing: 20) {
                            // Step Badge
                            HStack {
                                Text(slide.badge)
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(primaryRed)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(primaryRed.opacity(0.12))
                                    .cornerRadius(6)
                                Spacer()
                                Image(systemName: slide.iconName)
                                    .font(.system(size: 28))
                                    .foregroundColor(primaryRed)
                            }
                            
                            Spacer()
                            
                            Text(slide.title)
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(2)
                            
                            Text(slide.description)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Color(white: 0.75))
                                .lineSpacing(4)
                            
                            // Highlight Metric Pill
                            HStack(spacing: 6) {
                                Circle().fill(primaryRed).frame(width: 6, height: 6)
                                Text(slide.highlightMetric)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(8)
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity, maxHeight: 380)
                        .glassCard(cornerRadius: 22, glowColor: primaryRed, glowRadius: 16)
                        .padding(.horizontal, 20)
                        .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                
                // Page Indicator Dots
                HStack(spacing: 8) {
                    ForEach(0..<slides.count, id: \.self) { index in
                        Capsule()
                            .fill(currentStep == index ? primaryRed : Color.white.opacity(0.2))
                            .frame(width: currentStep == index ? 24 : 6, height: 6)
                            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentStep)
                    }
                }
                
                Spacer()
                
                // Bottom Button
                Button(action: nextStep) {
                    HStack(spacing: 8) {
                        Text(currentStep == slides.count - 1 ? "ENTER FIELD MODE" : "CONTINUE")
                            .font(.system(size: 14, weight: .black, design: .monospaced))
                            .tracking(1)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .black))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(primaryRed)
                            .shadow(color: primaryRed.opacity(0.4), radius: 14, x: 0, y: 4)
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }
    
    private func nextStep() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if currentStep < slides.count - 1 {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                currentStep += 1
            }
        } else {
            completeOnboarding()
        }
    }
    
    private func completeOnboarding() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        withAnimation(.easeInOut(duration: 0.3)) {
            isPresented = false
        }
    }
}
