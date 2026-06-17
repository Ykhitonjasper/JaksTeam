import Foundation
import SwiftUI

enum CrumbStatus: String, Codable, CaseIterable, Sendable {
    case active
    case returned
    case missed

    var displayName: String {
        switch self {
        case .active: "Active"
        case .returned: "Returned"
        case .missed: "Missed"
        }
    }

    var color: Color {
        switch self {
        case .active: AppTheme.warning
        case .returned: AppTheme.success
        case .missed: AppTheme.urgent
        }
    }

    var isCompleted: Bool {
        self == .returned || self == .missed
    }
}
