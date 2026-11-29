import Foundation
import UIKit
import PDFKit

public class PDFExportHelper {
    public static func generatePDF(for session: InspectionSession, report: MasterAuditReport?) -> Data {
        let pdfMetaData = [
            kCGPDFContextCreator: "SiteFlow AI Platform",
            kCGPDFContextAuthor: session.auditorName,
            kCGPDFContextTitle: "\(session.title) — Site Audit & Punch List Report"
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageWidth: CGFloat = 612.0
        let pageHeight: CGFloat = 792.0
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { context in
            context.beginPage()
            var currentY: CGFloat = 36.0
            
            // 1. Header Banner
            let headerRect = CGRect(x: 36, y: currentY, width: pageWidth - 72, height: 44)
            UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0).setFill()
            UIBezierPath(roundedRect: headerRect, cornerRadius: 8).fill()
            
            let bannerAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 13),
                .foregroundColor: UIColor.white
            ]
            "SITEFLOW AI  •  OFFICIAL SITE AUDIT & PUNCH LIST REPORT".draw(at: CGPoint(x: 48, y: currentY + 14), withAttributes: bannerAttrs)
            currentY += 56
            
            // 2. Project Metadata Header
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 22),
                .foregroundColor: UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0)
            ]
            session.title.draw(at: CGPoint(x: 36, y: currentY), withAttributes: titleAttrs)
            currentY += 28
            
            let metaAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 10, weight: .medium),
                .foregroundColor: UIColor.darkGray
            ]
            let dateStr = ISO8601DateFormatter().string(from: session.auditDate)
            let metaText = "Location: \(session.siteLocation.isEmpty ? "Site" : session.siteLocation)   |   Date: \(dateStr)   |   Auditor: \(session.auditorName)"
            metaText.draw(at: CGPoint(x: 36, y: currentY), withAttributes: metaAttrs)
            currentY += 20
            
            // 3. Stats Summary Bar
            let statsRect = CGRect(x: 36, y: currentY, width: pageWidth - 72, height: 32)
            UIColor(red: 0.96, green: 0.97, blue: 0.99, alpha: 1.0).setFill()
            UIBezierPath(roundedRect: statsRect, cornerRadius: 6).fill()
            
            let statsAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 10),
                .foregroundColor: UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0)
            ]
            let statsSummary = "Total Issues: \(session.totalCount)   •   Open: \(session.openCount)   •   In Progress: \(session.inProgressCount)   •   Closed: \(session.resolvedCount)"
            statsSummary.draw(at: CGPoint(x: 46, y: currentY + 9), withAttributes: statsAttrs)
            currentY += 44
            
            // 4. Executive Summary / AI Synthesis
            if let report = report {
                let sectionAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 11),
                    .foregroundColor: UIColor(red: 0.85, green: 0.47, blue: 0.02, alpha: 1.0)
                ]
                "FIELD ENGINEERING SYSTEMIC ANALYSIS & TRADE DIRECTIVES".draw(at: CGPoint(x: 36, y: currentY), withAttributes: sectionAttrs)
                currentY += 16
                
                let bodyAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 9.5),
                    .foregroundColor: UIColor.black
                ]
                let summaryRect = CGRect(x: 36, y: currentY, width: pageWidth - 72, height: 48)
                report.executiveSummary.draw(in: summaryRect, withAttributes: bodyAttrs)
                currentY += 56
            }
            
            // 5. Itemized Defects List
            let defectHeaderAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 11),
                .foregroundColor: UIColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0)
            ]
            "ITEMIZED DEFECTS (\(session.defects.count) ITEMS)".draw(at: CGPoint(x: 36, y: currentY), withAttributes: defectHeaderAttrs)
            currentY += 18
            
            for (idx, defect) in session.defects.enumerated() {
                let hasPhoto = !defect.photoDataList.isEmpty
                let textOffsetX: CGFloat = hasPhoto ? 106.0 : 46.0
                let textWidth = (pageWidth - 46.0) - textOffsetX
                
                let noteAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.italicSystemFont(ofSize: 8),
                    .foregroundColor: UIColor.gray
                ]
                let noteHeight: CGFloat
                if !defect.notes.isEmpty {
                    let measured = (defect.notes as NSString).boundingRect(
                        with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: noteAttrs,
                        context: nil
                    )
                    noteHeight = ceil(measured.height)
                } else {
                    noteHeight = 0
                }
                
                let contentHeight = defect.notes.isEmpty ? 40.0 : (36.0 + noteHeight + 10.0)
                let itemHeight = max(hasPhoto ? 64.0 : 44.0, contentHeight)
                
                // If approaching bottom, start new page before drawing item
                if currentY + itemHeight > pageHeight - 60 {
                    context.beginPage()
                    currentY = 40
                }
                
                let itemRect = CGRect(x: 36, y: currentY, width: pageWidth - 72, height: itemHeight)
                
                UIColor(red: 0.98, green: 0.98, blue: 0.99, alpha: 1.0).setFill()
                UIBezierPath(roundedRect: itemRect, cornerRadius: 6).fill()
                
                // Draw Photo thumbnail if available
                if hasPhoto, let photoData = defect.photoDataList.first, let img = UIImage(data: photoData) {
                    let thumbRect = CGRect(x: 44, y: currentY + 6, width: 52, height: 52)
                    img.draw(in: thumbRect)
                }
                
                // Title & Priority
                let itemTitleAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 10),
                    .foregroundColor: UIColor.black
                ]
                "\(idx + 1). [\(defect.severity.rawValue.uppercased())] \(defect.title)".draw(at: CGPoint(x: textOffsetX, y: currentY + 6), withAttributes: itemTitleAttrs)
                
                // Subtitle details
                let itemDetailAttrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 8.5),
                    .foregroundColor: UIColor.darkGray
                ]
                let detailsText = "Trade: \(defect.trade.rawValue) | Assignee: \(defect.assignee) | Status: \(defect.status.rawValue)"
                detailsText.draw(at: CGPoint(x: textOffsetX, y: currentY + 22), withAttributes: itemDetailAttrs)
                
                if !defect.notes.isEmpty {
                    let noteRect = CGRect(x: textOffsetX, y: currentY + 36, width: textWidth, height: noteHeight + 4)
                    (defect.notes as NSString).draw(
                        with: noteRect,
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: noteAttrs,
                        context: nil
                    )
                }
                
                currentY += itemHeight + 8
            }
            
            // 6. Signature & Sign-Off Block
            if currentY > pageHeight - 110 {
                context.beginPage()
                currentY = 40
            }
            
            currentY += 12
            let divider = UIBezierPath()
            divider.move(to: CGPoint(x: 36, y: currentY))
            divider.addLine(to: CGPoint(x: pageWidth - 36, y: currentY))
            UIColor.lightGray.setStroke()
            divider.lineWidth = 0.5
            divider.stroke()
            currentY += 12
            
            let signAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 9.5),
                .foregroundColor: UIColor.black
            ]
            "AUDITOR SIGN-OFF: \(session.auditorName) (\(session.auditorCompany.isEmpty ? "General Contractor" : session.auditorCompany))".draw(at: CGPoint(x: 36, y: currentY), withAttributes: signAttrs)
            
            if let sigData = session.auditorSignatureData, let sigImg = UIImage(data: sigData) {
                let sigRect = CGRect(x: pageWidth - 180, y: currentY - 6, width: 140, height: 40)
                sigImg.draw(in: sigRect)
            }
            
            // 7. Footer
            let footerY = pageHeight - 36
            let footerAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 8, weight: .medium),
                .foregroundColor: UIColor.gray
            ]
            let footerText = "Generated by SiteFlow AI"
            footerText.draw(at: CGPoint(x: 36, y: footerY), withAttributes: footerAttrs)
        }
        
        return data
    }
}
