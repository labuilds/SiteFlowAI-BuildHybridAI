import SwiftUI

public struct MasterReportView: View {
    public let session: InspectionSession
    @ObservedObject var aiManager = HybridAIManager.shared
    @Environment(\.colorScheme) private var colorScheme
    
    @State private var isSynthesizing: Bool = false
    @State private var report: MasterAuditReport? = nil
    @State private var showingShareSheet: Bool = false
    @State private var pdfData: Data? = nil
    
    public init(session: InspectionSession) {
        self.session = session
    }
    
    public var body: some View {
        let isDark = colorScheme == .dark
        let primaryRed = Color.adaptiveRed(isDark: isDark)
        
        ZStack {
            Color.adaptiveCanvas(isDark: isDark).ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Summary Header Glass
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "sparkles")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(primaryRed)
                            Text("Cloud Cross-Trade Synthesis")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Color.adaptiveTextPrimary(for: colorScheme))
                        }
                        
                        Text("Ingests all \(session.defects.count) walk items to flag cross-trade conflicts before contractor sign-off.")
                            .font(.system(size: 12))
                            .foregroundColor(Color.adaptiveTextSecondary(for: colorScheme))
                        
                        if report == nil {
                            Button(action: runCloudSynthesis) {
                                HStack(spacing: 6) {
                                    if isSynthesizing {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        Text("Analyzing...")
                                            .font(.system(size: 13, weight: .bold))
                                    } else {
                                        Image(systemName: "wand.and.stars")
                                        Text("Run Cloud Audit")
                                            .font(.system(size: 13, weight: .bold))
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(primaryRed)
                                        .shadow(color: primaryRed.opacity(isDark ? 0.4 : 0.2), radius: 8, y: 2)
                                )
                                .foregroundColor(.white)
                            }
                            .disabled(isSynthesizing || session.defects.isEmpty)
                            .padding(.top, 4)
                        }
                    }
                    .padding(14)
                    .glassCard(cornerRadius: 14)
                    
                    // Generated Report Sections
                    if let report = report {
                        // Executive Summary
                        VStack(alignment: .leading, spacing: 6) {
                            Text("SUPERINTENDENT SUMMARY")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(primaryRed)
                                .tracking(1)
                            Text(report.executiveSummary)
                                .font(.system(size: 13))
                                .foregroundColor(Color.adaptiveTextPrimary(for: colorScheme).opacity(0.9))
                                .lineSpacing(3)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 14)
                        
                        // Trade Conflict Warning
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 5) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(primaryRed)
                                    .font(.system(size: 12))
                                Text("TRADE CONFLICTS DETECTED")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(primaryRed)
                                    .tracking(1)
                            }
                            Text(report.rootCauseAnalysis)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Color.adaptiveTextPrimary(for: colorScheme).opacity(0.85))
                                .lineSpacing(3)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 14, glowColor: primaryRed, glowRadius: isDark ? 6 : 0)
                        
                        // Subcontractor Dispatch Notices
                        VStack(alignment: .leading, spacing: 8) {
                            Text("DISPATCH NOTICES")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundColor(Color.adaptiveTextSecondary(for: colorScheme))
                                .tracking(1)
                            
                            ForEach(report.tradeActionItems, id: \.self) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "arrow.right.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundColor(primaryRed)
                                        .padding(.top, 3)
                                    Text(item)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(Color.adaptiveTextPrimary(for: colorScheme).opacity(0.9))
                                }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassCard(cornerRadius: 14)
                        
                        // Export PDF Button
                        Button(action: exportPDF) {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.down.doc.fill")
                                Text("Export Certified PDF")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(primaryRed)
                                    .shadow(color: primaryRed.opacity(isDark ? 0.4 : 0.25), radius: 10, y: 3)
                            )
                            .foregroundColor(.white)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Site Dispatch")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingShareSheet) {
            if let data = pdfData {
                ShareSheet(items: [data])
            }
        }
    }
    
    private func runCloudSynthesis() {
        isSynthesizing = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task {
            let res = await aiManager.synthesizeMasterAudit(for: session)
            self.report = res
            self.isSynthesizing = false
        }
    }
    
    private func exportPDF() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let data = PDFExportHelper.generatePDF(for: session, report: report)
        self.pdfData = data
        self.showingShareSheet = true
    }
}
