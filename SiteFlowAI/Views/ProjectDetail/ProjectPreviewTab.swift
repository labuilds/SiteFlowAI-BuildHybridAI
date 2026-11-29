import SwiftUI
import UIKit

public struct ProjectPreviewTab: View {
    @Binding public var session: InspectionSession
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var aiManager = HybridAIManager.shared
    
    public init(session: Binding<InspectionSession>) {
        self._session = session
    }
    
    private var inProgressCount: Int {
        session.defects.filter { $0.status == .inProgress }.count
    }
    
    private var defectPages: [[(index: Int, defect: DefectItem)]] {
        let indexed = session.defects.enumerated().map { (index: $0.offset + 1, defect: $0.element) }
        guard !indexed.isEmpty else { return [[]] }
        
        var pages: [[(index: Int, defect: DefectItem)]] = []
        var current: [(index: Int, defect: DefectItem)] = []
        var weight = 0
        
        for item in indexed {
            let itemWeight = item.defect.photoDataList.isEmpty ? 1 : 2
            let limit = pages.isEmpty ? 4 : 5
            if !current.isEmpty && (weight + itemWeight > limit) {
                pages.append(current)
                current = [item]
                weight = itemWeight
            } else {
                current.append(item)
                weight += itemWeight
            }
        }
        if !current.isEmpty {
            pages.append(current)
        }
        return pages
    }
    
    public var body: some View {
        let isDark = themeManager.isDarkMode(for: colorScheme)
        let pages = defectPages
        
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                // Paginated White Paper Sheets
                ForEach(0..<pages.count, id: \.self) { pageIdx in
                    paperPage(
                        pageNumber: pageIdx + 1,
                        totalPages: pages.count,
                        items: pages[pageIdx],
                        isFirstPage: pageIdx == 0,
                        isLastPage: pageIdx == pages.count - 1
                    )
                }
                
                Spacer(minLength: 90)
            }
            .padding(14)
        }
        .background(isDark ? Color(red: 0.06, green: 0.07, blue: 0.09) : Color(red: 0.93, green: 0.94, blue: 0.96))
    }
    
    // MARK: - Paginated Paper Sheet
    @ViewBuilder
    private func paperPage(
        pageNumber: Int,
        totalPages: Int,
        items: [(index: Int, defect: DefectItem)],
        isFirstPage: Bool,
        isLastPage: Bool
    ) -> some View {
        let inkPrimary = Color(red: 0.10, green: 0.14, blue: 0.22)
        let inkSecondary = Color(red: 0.42, green: 0.47, blue: 0.56)
        let hairline = Color(red: 0.89, green: 0.91, blue: 0.94)
        
        VStack(alignment: .leading, spacing: 14) {
            if isFirstPage {
                // Top Right Report Timestamp
                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Report")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(inkPrimary)
                        Text("Generated on \(formattedDate(Date()))")
                            .font(.system(size: 9))
                            .foregroundColor(inkSecondary)
                    }
                }
                
                // Project Title & Metadata
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.title.isEmpty ? "Site Inspection" : session.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(inkPrimary)
                    
                    HStack(spacing: 12) {
                        Label(formattedDate(session.auditDate), systemImage: "calendar")
                        if !session.siteLocation.isEmpty {
                            Label(session.siteLocation, systemImage: "mappin.and.ellipse")
                                .lineLimit(1)
                        }
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(inkSecondary)
                }
                
                // Unified 4-Stat Summary Strip with Hairline Dividers
                HStack(spacing: 0) {
                    unifiedStatCell(count: "\(session.totalCount)", label: "Total Issues", icon: "doc.text", color: inkPrimary)
                    Divider().frame(height: 28).background(hairline)
                    unifiedStatCell(count: "\(session.openCount)", label: "Open", icon: "exclamationmark.circle", color: Color.statusRed)
                    Divider().frame(height: 28).background(hairline)
                    unifiedStatCell(count: "\(inProgressCount)", label: "In Progress", icon: "arrow.triangle.2.circlepath", color: Color.safetyAmber)
                    Divider().frame(height: 28).background(hairline)
                    unifiedStatCell(count: "\(session.resolvedCount)", label: "Resolved", icon: "checkmark.circle", color: Color.statusGreen)
                }
                .padding(.vertical, 10)
                .background(Color(red: 0.98, green: 0.99, blue: 1.0))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(hairline, lineWidth: 1)
                )
                
                Text("Issues (\(session.defects.count))")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(inkPrimary)
                    .padding(.top, 2)
            }
            
            // Findings for this page
            if items.isEmpty && isFirstPage {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 24))
                        .foregroundColor(Color.statusGreen)
                    Text("No issues logged yet.")
                        .font(.system(size: 12.5))
                        .foregroundColor(inkSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else {
                VStack(spacing: 10) {
                    ForEach(items, id: \.defect.id) { item in
                        paperFindingRow(index: item.index, defect: item.defect, inkPrimary: inkPrimary, inkSecondary: inkSecondary, hairline: hairline)
                    }
                }
            }
            
            // Summary & Sign-Off Block on Last Page
            if isLastPage {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Summary")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(inkPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(red: 0.93, green: 0.95, blue: 0.98))
                        .cornerRadius(6)
                    
                    HStack(alignment: .top, spacing: 0) {
                        summaryColumn(
                            icon: "building.2",
                            title: "Auditor Company",
                            value: session.auditorCompany.isEmpty ? "—" : session.auditorCompany,
                            inkPrimary: inkPrimary,
                            inkSecondary: inkSecondary
                        )
                        Divider().frame(height: 36).background(hairline)
                        summaryColumn(
                            icon: "person",
                            title: "Auditor Name",
                            value: session.auditorName.isEmpty ? "—" : session.auditorName,
                            inkPrimary: inkPrimary,
                            inkSecondary: inkSecondary
                        )
                        Divider().frame(height: 36).background(hairline)
                        VStack(alignment: .leading, spacing: 3) {
                            Label("Signature", systemImage: "signature")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(inkSecondary)
                            if let sigData = session.auditorSignatureData, let uiSig = UIImage(data: sigData) {
                                Image(uiImage: uiSig)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(height: 24)
                            } else {
                                Text("—")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(inkPrimary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                    }
                    .padding(.vertical, 10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(hairline, lineWidth: 1)
                    )
                }
                .padding(.top, 4)
            }
            
            // Page Footer
            HStack {
                Text("Page \(pageNumber) of \(totalPages)")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(inkSecondary)
                Spacer()
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(6)
        .shadow(color: Color.black.opacity(0.08), radius: 6, y: 2)
    }
    
    private func unifiedStatCell(count: String, label: String, icon: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
            VStack(alignment: .leading, spacing: 1) {
                Text(count)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Color(red: 0.10, green: 0.14, blue: 0.22))
                Text(label)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundColor(Color(red: 0.42, green: 0.47, blue: 0.56))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    private func paperFindingRow(index: Int, defect: DefectItem, inkPrimary: Color, inkSecondary: Color, hairline: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top Row: #001 + Title + Severity/Status Pills
            HStack(alignment: .top, spacing: 6) {
                Text(String(format: "#%03d", index))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color(red: 0.94, green: 0.95, blue: 0.97))
                    .foregroundColor(inkSecondary)
                    .cornerRadius(4)
                
                Text(defect.title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer(minLength: 4)
                
                HStack(spacing: 4) {
                    Text(defect.severity.rawValue)
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(defect.severity.color.opacity(0.15))
                        .foregroundColor(defect.severity.color)
                        .cornerRadius(4)
                    
                    Text(defect.status.rawValue.uppercased())
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(defect.status.badgeColor.opacity(0.15))
                        .foregroundColor(defect.status.badgeColor)
                        .cornerRadius(4)
                }
                .fixedSize()
            }
            
            // Metadata Lines (Clean wrap, never truncated)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 12) {
                    Label(defect.assignee.isEmpty ? "Unassigned" : defect.assignee, systemImage: "person")
                        .lineLimit(1)
                    Label(defect.trade.rawValue, systemImage: "tag")
                        .lineLimit(1)
                }
                if !defect.location.isEmpty {
                    Label(defect.location, systemImage: "mappin")
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .font(.system(size: 10))
            .foregroundColor(inkSecondary)
            
            // Corrective Action
            if !defect.recommendedAction.isEmpty {
                Text(defect.recommendedAction)
                    .font(.system(size: 11))
                    .foregroundColor(inkPrimary)
                    .lineSpacing(2)
            }
            
            // Multi-Photo Grid (Up to 4 photos, all visible without scrolling)
            if !defect.photoDataList.isEmpty {
                let photos = Array(defect.photoDataList.prefix(4))
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 6),
                    GridItem(.flexible(), spacing: 6)
                ], spacing: 6) {
                    ForEach(0..<photos.count, id: \.self) { idx in
                        if let uiImg = UIImage(data: photos[idx]) {
                            Image(uiImage: uiImg)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(height: 92)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .cornerRadius(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(hairline, lineWidth: 1)
                                )
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(10)
        .background(Color.white)
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(hairline, lineWidth: 1)
        )
    }
    
    private func summaryColumn(icon: String, title: String, value: String, inkPrimary: Color, inkSecondary: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: icon)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(inkSecondary)
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(inkPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }
    
    // MARK: - Helpers
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    public static func exportAndSharePDF(for session: InspectionSession) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let pdfData = PDFExportHelper.generatePDF(for: session, report: HybridAIManager.shared.currentReport)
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
}
