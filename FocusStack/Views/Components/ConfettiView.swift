import SwiftUI

// MARK: - Particle

private struct ConfettiParticle {
    let color:     Color
    let size:      CGFloat
    let isRect:    Bool        // rectangle vs circle
    let startX:    CGFloat     // normalised 0…1 across screen width
    let velX:      CGFloat     // pts/s horizontal
    let velY:      CGFloat     // pts/s (negative = upward)
    let gravity:   CGFloat     // pts/s² downward acceleration
    let rotStart:  Double      // initial rotation (radians)
    let rotSpeed:  Double      // radians/s
    let waveAmp:   CGFloat
    let waveFreq:  Double
    let delay:     Double

    private static let palette: [Color] = [
        Color(red: 1.0,  green: 0.42, blue: 0.42),
        Color(red: 1.0,  green: 0.85, blue: 0.24),
        Color(red: 0.42, green: 0.79, blue: 0.47),
        Color(red: 0.30, green: 0.59, blue: 1.0),
        Color(red: 1.0,  green: 0.57, blue: 0.17),
        Color(red: 0.85, green: 0.47, blue: 1.0),
        Color(red: 1.0,  green: 0.42, blue: 0.84),
    ]

    init(intensity: ConfettiView.Intensity) {
        color    = Self.palette.randomElement()!
        size     = .random(in: 6...13)
        isRect   = Bool.random()
        startX   = 0.5   // always centre-bottom
        waveAmp  = 0
        waveFreq = 0
        rotStart = .random(in: 0...(2 * .pi))
        rotSpeed = .random(in: -7.0...7.0)

        // ±15° cone from straight up  (30° total spread)
        let angle = Double.random(in: -(Double.pi / 12)...(Double.pi / 12))

        switch intensity {
        case .small:
            let speed = CGFloat.random(in: 750...1100)
            velY    = -speed * CGFloat(cos(angle))
            velX    =  speed * CGFloat(sin(angle))
            gravity = .random(in: 680...900)
            delay   = .random(in: 0...0.08)
        case .big:
            let speed = CGFloat.random(in: 900...1400)
            velY    = -speed * CGFloat(cos(angle))
            velX    =  speed * CGFloat(sin(angle))
            gravity = .random(in: 780...1050)
            delay   = .random(in: 0...0.18)
        }
    }

    func position(at t: Double, canvasSize: CGSize) -> CGPoint {
        let dt = CGFloat(max(t - delay, 0))
        let x  = startX * canvasSize.width
                 + velX * dt
                 + waveAmp * sin(CGFloat(waveFreq) * dt * 2 * .pi)
        let y  = (canvasSize.height + 16)
                 + velY * dt
                 + 0.5 * gravity * dt * dt
        return CGPoint(x: x, y: y)
    }

    func rotation(at t: Double) -> CGFloat {
        CGFloat(rotStart + rotSpeed * max(t - delay, 0))
    }

    func alpha(at t: Double, duration: Double) -> Double {
        let dt = t - delay
        guard dt > 0, t < duration else { return 0 }
        let fadeFrom = duration * 0.75
        return t > fadeFrom ? (duration - t) / (duration - fadeFrom) : 1.0
    }
}

// MARK: - ConfettiView

struct ConfettiView: View {
    enum Intensity { case small, big }
    let intensity: Intensity

    private var particleCount: Int    { intensity == .small ? 40  : 100 }
    private var duration:      Double { intensity == .small ? 1.4 : 2.4 }

    @State private var particles: [ConfettiParticle] = []
    @State private var start:     Date = .now
    @State private var active:    Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: !active)) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSince(start)
                for p in particles {
                    let a = p.alpha(at: t, duration: duration)
                    guard a > 0.01 else { continue }
                    let pos = p.position(at: t, canvasSize: size)
                    guard pos.y < size.height + 40 else { continue }

                    let rot = p.rotation(at: t)
                    let tf  = CGAffineTransform(translationX: pos.x, y: pos.y)
                              .rotated(by: rot)

                    let path: Path = p.isRect
                        ? Path(CGRect(x: -p.size / 2, y: -p.size * 0.28,
                                      width: p.size,  height: p.size * 0.56))
                              .applying(tf)
                        : Path(ellipseIn: CGRect(x: -p.size / 2, y: -p.size / 2,
                                                  width: p.size,  height: p.size))
                              .applying(tf)

                    ctx.fill(path, with: .color(p.color.opacity(a)))
                }
            }
        }
        .onAppear {
            start     = .now
            particles = (0..<particleCount).map { _ in ConfettiParticle(intensity: intensity) }
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(duration + 0.3))
                active = false
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
