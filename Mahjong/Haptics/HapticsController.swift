import UIKit

/// Pre-creates generators and calls prepare() so the first tap is not late.
@MainActor
final class HapticsController {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let notice = UINotificationFeedbackGenerator()
    var isEnabled = true

    func prewarm() {
        light.prepare()
        medium.prepare()
        rigid.prepare()
        notice.prepare()
    }

    func tap() {
        guard isEnabled else { return }
        light.impactOccurred()
        light.prepare()
    }

    func blocked() {
        guard isEnabled else { return }
        rigid.impactOccurred(intensity: 0.7)
        rigid.prepare()
    }

    func match() {
        guard isEnabled else { return }
        medium.impactOccurred()
        medium.prepare()
    }

    func win() {
        guard isEnabled else { return }
        notice.notificationOccurred(.success)
        notice.prepare()
    }

    func warning() {
        guard isEnabled else { return }
        notice.notificationOccurred(.warning)
        notice.prepare()
    }
}
