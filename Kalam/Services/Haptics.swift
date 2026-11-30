import UIKit

enum Haptics {
    private static var isEnabled: Bool {
        let d = AppGroup.sharedDefaults
        if d.object(forKey: ThemeStore.hapticsEnabledKey) == nil { return true }
        return d.bool(forKey: ThemeStore.hapticsEnabledKey)
    }

    static func tap() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func flip() {
        guard isEnabled else { return }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func learning() {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
