import SpriteKit
import UIKit

enum ConfettiBurst {

    /// Fires `bursts` emitters across the scene over `duration` seconds. Each burst lives
    /// `emitterLifetime` seconds after spawning. Designed to feel generous — Carm loves it.
    static func celebrate(on scene: SKScene, duration: TimeInterval = 5.0, bursts: Int = 8, emitterLifetime: TimeInterval = 3.5) {
        let spacing = duration / Double(bursts)
        for i in 0..<bursts {
            let delay = SKAction.wait(forDuration: Double(i) * spacing)
            scene.run(SKAction.sequence([
                delay,
                SKAction.run { addBurst(on: scene, lifetime: emitterLifetime) }
            ]))
        }
    }

    private static func addBurst(on scene: SKScene, lifetime: TimeInterval) {
        let x = CGFloat.random(in: scene.size.width * 0.1...scene.size.width * 0.9)
        let y = scene.size.height * 0.85  // emit from near top
        let emitter = makeEmitter()
        emitter.position = CGPoint(x: x, y: y)
        emitter.zPosition = 100
        scene.addChild(emitter)
        scene.run(SKAction.sequence([
            SKAction.wait(forDuration: lifetime),
            SKAction.run { emitter.removeFromParent() }
        ]))
    }

    private static func makeEmitter() -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = generateConfettiTexture()
        e.particleBirthRate = 160
        e.numParticlesToEmit = 250
        e.particleLifetime = 4.5
        e.particleLifetimeRange = 1.0
        e.particleSpeed = 280
        e.particleSpeedRange = 120
        e.emissionAngle = .pi * 1.5   // downward
        e.emissionAngleRange = .pi * 0.5
        e.yAcceleration = -220
        e.xAcceleration = 0
        e.particleRotationSpeed = 2.0
        e.particleRotationRange = .pi * 2
        e.particleScale = 0.6
        e.particleScaleRange = 0.3
        e.particleColorBlendFactor = 1.0
        e.particleColorSequence = SKKeyframeSequence(
            keyframeValues: [
                UIColor.systemPink, UIColor.systemYellow, UIColor.systemBlue,
                UIColor.systemGreen, UIColor.systemPurple, UIColor.systemOrange,
            ],
            times: [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
        )
        e.particleAlpha = 1.0
        e.particleAlphaSpeed = -0.2
        return e
    }

    private static func generateConfettiTexture() -> SKTexture {
        let size = CGSize(width: 12, height: 18)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { _ in
            UIColor.white.setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 2).fill()
        }
        return SKTexture(image: img)
    }
}
