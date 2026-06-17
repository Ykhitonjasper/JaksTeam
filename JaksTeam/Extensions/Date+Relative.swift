import Foundation

extension Date {
    func relativeDescription() -> String {
        let interval = timeIntervalSinceNow
        let absInterval = abs(interval)

        if absInterval < 60 { return "just now" }
        if absInterval < 3600 { return "\(Int(absInterval / 60))m ago" }
        if absInterval < 86400 { return "\(Int(absInterval / 3600))h ago" }
        if absInterval < 604800 { return "\(Int(absInterval / 86400))d ago" }

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: self)
    }
}
