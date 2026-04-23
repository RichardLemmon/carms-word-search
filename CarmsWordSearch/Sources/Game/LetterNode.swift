import SpriteKit
import UIKit

final class LetterNode: SKSpriteNode {

    let cell: GridCell
    let character: Character

    private let label: SKLabelNode
    private let background: SKShapeNode
    private static let defaultFill = UIColor(white: 0.98, alpha: 1.0)
    private static let highlightAlpha: CGFloat = 0.4

    /// The color this cell locks into when the word it belongs to is found. Nil means "not yet found."
    private(set) var lockColor: UIColor?

    init(cell: GridCell, character: Character, size: CGSize) {
        self.cell = cell
        self.character = character

        let bg = SKShapeNode(rectOf: size, cornerRadius: 6)
        bg.fillColor = Self.defaultFill
        bg.strokeColor = UIColor(white: 0.85, alpha: 1.0)
        bg.lineWidth = 1
        self.background = bg

        let label = SKLabelNode(text: String(character))
        label.fontName = "Helvetica-Bold"
        label.fontSize = size.height * 0.55
        label.fontColor = UIColor(white: 0.15, alpha: 1.0)
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        self.label = label

        super.init(texture: nil, color: .clear, size: size)
        addChild(bg)
        addChild(label)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("not implemented") }

    /// Temporarily highlights the cell (e.g., during selection).
    func setTransientHighlight(_ color: UIColor?) {
        if let color = color {
            background.fillColor = color.withAlphaComponent(Self.highlightAlpha)
        } else if let lock = lockColor {
            background.fillColor = lock.withAlphaComponent(Self.highlightAlpha)
        } else {
            background.fillColor = Self.defaultFill
        }
    }

    /// Locks this cell to the word's per-word color (persists until New Puzzle).
    func lock(to color: UIColor) {
        lockColor = color
        background.fillColor = color.withAlphaComponent(Self.highlightAlpha)
    }

    func unlock() {
        lockColor = nil
        background.fillColor = Self.defaultFill
    }

    /// Starts a soft breathing glow used for the Hint button.
    func startGlow(tint: UIColor) {
        removeAction(forKey: "glow")
        let pulse = SKAction.customAction(withDuration: 1.2) { [weak self] _, t in
            let frac = (sin(CGFloat(t) * .pi) + 1) / 2  // 0..1..0
            let alpha = 0.12 + frac * 0.14              // 0.12..0.26 — deliberately subtle
            self?.background.fillColor = tint.withAlphaComponent(alpha)
        }
        run(SKAction.repeatForever(pulse), withKey: "glow")
    }

    func stopGlow() {
        removeAction(forKey: "glow")
        setTransientHighlight(nil)
    }
}
