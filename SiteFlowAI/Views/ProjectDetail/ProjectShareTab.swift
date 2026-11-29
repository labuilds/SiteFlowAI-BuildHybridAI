import SwiftUI
import UIKit

public struct ProjectShareTab: View {
    @Binding public var session: InspectionSession
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    @ObservedObject private var syncService = FirestoreSyncService.shared
    
    @State private var isCloudUploading: Bool = false
    @State private var cloudUploadSuccess: Bool = false
    @State private var toastMessage: String? = nil
    
    public init(session: Binding<InspectionSession>) {
        self._session = session
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // 1. Share Section Header
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Share & Export Documents")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        VStack(spacing: 0) {
                            // Export to PDF
                            shareRow(
                                icon: "doc.richtext.fill",
                                iconColor: Color.statusRed,
                                title: "Export to PDF",
                                subtitle: "Official certified site inspection report with photos",
                                showChevron: true,
                                isDark: isDark
                            ) {
                                exportPDF()
                            }
                            
                            Divider().padding(.leading, 54)
                            
                            // Print Inspection Report
                            shareRow(
                                icon: "printer.fill",
                                iconColor: Color.primaryNavyLight,
                                title: "Print Report (AirPrint)",
                                subtitle: "Direct print to wireless site or office printer",
                                showChevron: true,
                                isDark: isDark
                            ) {
                                printReport()
                            }
                            
                            Divider().padding(.leading, 54)
                            
                            // Copy Text Summary
                            shareRow(
                                icon: "doc.on.doc.fill",
                                iconColor: Color.statusBlue,
                                title: "Copy Executive Summary",
                                subtitle: "Copy formatted punch-list highlights for email/Slack",
                                showChevron: true,
                                isDark: isDark
                            ) {
                                copySummary()
                            }
                            
                            Divider().padding(.leading, 54)
                            
                            // Export to CSV
                            shareRow(
                                icon: "tablecells.fill",
                                iconColor: Color(red: 0.15, green: 0.65, blue: 0.35),
                                title: "Export to CSV",
                                subtitle: "Raw structured defect catalog for spreadsheet import",
                                showChevron: true,
                                isDark: isDark
                            ) {
                                exportCSV()
                            }
                            
                            Divider().padding(.leading, 54)
                            
                            // Export to Excel (with photos)
                            shareRow(
                                icon: "tablecells.badge.ellipsis",
                                iconColor: Color(red: 0.12, green: 0.55, blue: 0.25),
                                title: "Export to Excel (with photos)",
                                subtitle: "Interactive table with embedded markup images",
                                showChevron: true,
                                isDark: isDark
                            ) {
                                exportExcel(withPhotos: true)
                            }
                            
                            Divider().padding(.leading, 54)
                            
                            // Export All Images
                            let hasPhotos = session.totalPhotoCount > 0
                            shareRow(
                                icon: "photo.stack.fill",
                                iconColor: Color.safetyAmber,
                                title: "Export All Photos",
                                subtitle: hasPhotos ? "\(session.totalPhotoCount) annotated defect photos" : "No photos attached yet",
                                showChevron: hasPhotos,
                                isDark: isDark
                            ) {
                                exportAllImages()
                            }
                            .disabled(!hasPhotos)
                            .opacity(hasPhotos ? 1.0 : 0.45)
                        }
                        .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    }
                    
                    // 2. Cloud Section Header
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Cloud & Team Collaboration")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        
                        VStack(spacing: 0) {
                            Button(action: uploadToCloud) {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.statusBlue.opacity(0.14))
                                            .frame(width: 40, height: 40)
                                        
                                        Image(systemName: isCloudUploading ? "arrow.triangle.2.circlepath" : "icloud.and.arrow.up.fill")
                                            .font(.system(size: 18))
                                            .foregroundColor(Color.statusBlue)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Sync to Cloud")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                                        
                                        Text(cloudUploadSuccess ? "✓ Synced — Cloud AI Ready" : "Backup project & share with superintendents")
                                            .font(.system(size: 12))
                                            .foregroundColor(cloudUploadSuccess ? Color.statusGreen : Color.adaptiveTextSecondary(isDark: isDark))
                                            .multilineTextAlignment(.leading)
                                    }
                                    
                                    Spacer()
                                    
                                    if isCloudUploading {
                                        ProgressView().tint(Color.statusBlue)
                                    } else {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                                    }
                                }
                                .padding(14)
                            }
                        }
                        .nativeGlassRounded(cornerRadius: 14, isDark: isDark)
                    }
                    
                    Spacer(minLength: 80)
                }
                .padding(16)
            }
            
            // Floating Toast Feedback
            if let toast = toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color.statusGreen)
                    Text(toast)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .nativeGlassTinted(color: Color.primaryNavy, cornerRadius: 24)
                .padding(.bottom, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
    
    // MARK: - Row Subview
    @ViewBuilder
    private func shareRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String,
        showChevron: Bool,
        isDark: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(0.14))
                        .frame(width: 38, height: 38)
                    
                    Image(systemName: icon)
                        .font(.system(size: 17))
                        .foregroundColor(iconColor)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.adaptiveTextPrimary(isDark: isDark))
                    
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark))
                        .multilineTextAlignment(.leading)
                }
                
                Spacer()
                
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.adaptiveTextSecondary(isDark: isDark).opacity(0.6))
                }
            }
            .padding(14)
        }
    }
    
    // MARK: - Export Logic
    private func exportPDF() {
        let pdfData = PDFExportHelper.generatePDF(for: session, report: aiManager.currentReport)
        let sanitizedName = session.title.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: " ", with: "_")
        let filename = "\(sanitizedName.isEmpty ? "SiteFlow_Audit" : sanitizedName)_Report.pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            try pdfData.write(to: tempURL)
            ShareSheetPresenter.present(items: [tempURL])
        } catch {
            ShareSheetPresenter.present(items: [pdfData])
        }
    }
    
    private func printReport() {
        let pdfData = PDFExportHelper.generatePDF(for: session, report: aiManager.currentReport)
        ShareSheetPresenter.printPDF(data: pdfData)
    }
    
    private func copySummary() {
        var summary = "SITEFLOW AI INSPECTION SUMMARY\n"
        summary += "Project: \(session.title)\n"
        summary += "Location: \(session.siteLocation)\n"
        summary += "Date: \(ISO8601DateFormatter().string(from: session.auditDate))\n"
        summary += "Auditor: \(session.auditorName) (\(session.auditorCompany))\n"
        summary += "----------------------------------------\n"
        summary += "Total Defects: \(session.totalCount) (Critical/High: \(session.criticalCount + session.highCount))\n\n"
        
        for (i, d) in session.defects.enumerated() {
            summary += "\(i+1). [\(d.trade.rawValue.uppercased()) - \(d.severity.rawValue.uppercased())] \(d.title)\n"
            summary += "   Location: \(d.location)\n"
            summary += "   Assignee: \(d.assignee)\n"
            summary += "   Action: \(d.recommendedAction)\n\n"
        }
        
        UIPasteboard.general.string = summary
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        showToast("Summary copied to clipboard!")
    }
    
    private func exportCSV() {
        guard let csvData = ExportDataHelper.generateCSV(for: session) else { return }
        let sanitizedName = session.title.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: " ", with: "_")
        let filename = "\(sanitizedName.isEmpty ? "SiteFlow_Defects" : sanitizedName).csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            try csvData.write(to: tempURL)
            ShareSheetPresenter.present(items: [tempURL])
        } catch {
            ShareSheetPresenter.present(items: [csvData])
        }
    }
    
    private func exportExcel(withPhotos: Bool) {
        guard let htmlData = ExportDataHelper.generateExcelHTML(for: session, includePhotos: withPhotos) else { return }
        let sanitizedName = session.title.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: " ", with: "_")
        let filename = "\(sanitizedName.isEmpty ? "SiteFlow_Spreadsheet" : sanitizedName).xls"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            try htmlData.write(to: tempURL)
            ShareSheetPresenter.present(items: [tempURL])
        } catch {
            ShareSheetPresenter.present(items: [htmlData])
        }
    }
    
    private func exportAllImages() {
        var images: [UIImage] = []
        if let cover = session.coverImageData, let uiImg = UIImage(data: cover) {
            images.append(uiImg)
        }
        for defect in session.defects {
            for photo in defect.photoDataList {
                if let uiImg = UIImage(data: photo) {
                    images.append(uiImg)
                }
            }
        }
        
        if images.isEmpty {
            showToast("No photos currently attached to this audit.")
        } else {
            ShareSheetPresenter.present(items: images)
        }
    }
    
    private func uploadToCloud() {
        isCloudUploading = true
        Task {
            syncService.activeSession = session
            await syncService.syncToFirestore()
            await MainActor.run {
                isCloudUploading = false
                cloudUploadSuccess = true
                showToast("Synced securely to Firestore Cloud!")
            }
        }
    }
    
    private func showToast(_ msg: String) {
        withAnimation {
            toastMessage = msg
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation {
                if toastMessage == msg {
                    toastMessage = nil
                }
            }
        }
    }
}
