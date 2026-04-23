import UIKit
import AudioToolbox

final class Feedback {
    static let shared = Feedback()

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let successHaptic = UINotificationFeedbackGenerator()

    private init() {
        lightHaptic.prepare()
        successHaptic.prepare()
    }

    func foundWord() {
        lightHaptic.impactOccurred()
        AudioServicesPlaySystemSound(1103) // soft "tink"
    }

    func celebrate() {
        successHaptic.notificationOccurred(.success)
        AudioServicesPlaySystemSound(1025) // three-tone celebratory chime
    }
}
