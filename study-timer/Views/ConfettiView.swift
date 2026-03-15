//
//  ConfettiView.swift
//  study-timer
//
//  Focus Study Timer – Celebration confetti animation overlay.
//

import SwiftUI

/// A confetti particle emitter rendered with Canvas + TimelineView.
struct ConfettiView: View {
    @Binding var isActive: Bool

    @State private var particles: [ConfettiParticle] = []
    @State private var startTime: Date?

    private let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple, .pink, .mint, .indigo]
    private let particleCount = 80
    private let duration: TimeInterval = 3.0

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                guard let start = startTime else { return }
                let elapsed = timeline.date.timeIntervalSince(start)

                for particle in particles {
                    let t = elapsed / duration
                    guard t <= 1.2 else { continue }

                    let x = particle.startX * size.width + particle.velocityX * CGFloat(elapsed) * 60
                    let y = particle.startY + particle.velocityY * CGFloat(elapsed) * 60 + 0.5 * 300 * CGFloat(elapsed * elapsed)
                    let rotation = Angle.degrees(particle.rotation + particle.rotationSpeed * elapsed * 60)
                    let opacity = max(0, 1.0 - t)

                    var contextCopy = context
                    contextCopy.opacity = opacity
                    contextCopy.translateBy(x: x, y: y)
                    contextCopy.rotate(by: rotation)

                    let rect = CGRect(
                        x: -particle.size / 2,
                        y: -particle.size / 2,
                        width: particle.size,
                        height: particle.size * particle.aspectRatio
                    )

                    if particle.isCircle {
                        contextCopy.fill(
                            Circle().path(in: rect),
                            with: .color(particle.color)
                        )
                    } else {
                        contextCopy.fill(
                            RoundedRectangle(cornerRadius: 2).path(in: rect),
                            with: .color(particle.color)
                        )
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onChange(of: isActive) { _, newValue in
            if newValue {
                spawnParticles()
                DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.5) {
                    isActive = false
                    particles = []
                    startTime = nil
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func spawnParticles() {
        startTime = Date()
        particles = (0..<particleCount).map { _ in
            ConfettiParticle(
                startX: CGFloat.random(in: 0.1...0.9),
                startY: CGFloat.random(in: -40...(-10)),
                velocityX: CGFloat.random(in: -2...2),
                velocityY: CGFloat.random(in: 0.5...3),
                rotation: Double.random(in: 0...360),
                rotationSpeed: Double.random(in: -4...4),
                size: CGFloat.random(in: 6...12),
                aspectRatio: CGFloat.random(in: 0.5...1.5),
                isCircle: Bool.random(),
                color: colors.randomElement() ?? .blue
            )
        }
    }
}

private struct ConfettiParticle {
    let startX: CGFloat
    let startY: CGFloat
    let velocityX: CGFloat
    let velocityY: CGFloat
    let rotation: Double
    let rotationSpeed: Double
    let size: CGFloat
    let aspectRatio: CGFloat
    let isCircle: Bool
    let color: Color
}

#Preview {
    ConfettiView(isActive: .constant(true))
}
