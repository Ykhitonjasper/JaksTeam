import Foundation
import PDFKit
import UIKit

struct JaksTeamExporter {
    static func exportPDF(crumbs: [Crumb]) -> URL? {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 612, height: 792))

        let data = renderer.pdfData { context in
            context.beginPage()

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 24),
                .foregroundColor: UIColor.label
            ]
            "JaksTeam Export".draw(at: CGPoint(x: 40, y: 40), withAttributes: titleAttributes)

            let dateFormatter = DateFormatter()
            dateFormatter.dateStyle = .medium
            dateFormatter.timeStyle = .short

            var yPosition: CGFloat = 100
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.label
            ]

            for crumb in crumbs {
                crumb.title.draw(at: CGPoint(x: 40, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 18

                if let subtitle = crumb.subtitle {
                    subtitle.draw(at: CGPoint(x: 40, y: yPosition), withAttributes: bodyAttributes)
                    yPosition += 18
                }

                dateFormatter.string(from: crumb.timestamp).draw(at: CGPoint(x: 40, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 18

                "\(crumb.latitude), \(crumb.longitude)".draw(at: CGPoint(x: 40, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 28

                if yPosition > 700 {
                    context.beginPage()
                    yPosition = 40
                }
            }
        }

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("JaksTeam_Export_\(Date().timeIntervalSince1970).pdf")
        try? data.write(to: tempURL)
        return tempURL
    }
}
