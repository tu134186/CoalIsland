import UIKit

enum Haptics {
    static func tap(strong: Bool) {
        let gen = UIImpactFeedbackGenerator(style: strong ? .medium : .light)
        gen.prepare()
        gen.impactOccurred()
    }

    static func success() {
        let gen = UINotificationFeedbackGenerator()
        gen.prepare()
        gen.notificationOccurred(.success)
    }
}
