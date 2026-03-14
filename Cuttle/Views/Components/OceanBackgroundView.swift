// OceanBackgroundView.swift
// CuttleClash — Deep ocean animated background

import SwiftUI

struct OceanBackgroundView: View {
    @State private var phase: CGFloat = 0
    @State private var causticPhase: CGFloat = 0
    var theme: OceanTheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                // Deep gradient base
                let bgGradient = Gradient(colors: theme.backgroundColors)
                context.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .linearGradient(bgGradient,
                                          startPoint: CGPoint(x: size.width / 2, y: 0),
                                          endPoint: CGPoint(x: size.width / 2, y: size.height))
                )

                let time = timeline.date.timeIntervalSinceReferenceDate

                // Caustic light patterns
                drawCaustics(context: context, size: size, time: time)

                // Floating bioluminescent particles
                drawParticles(context: context, size: size, time: time)
                
                // Drifting bubbles
                drawBubbles(context: context, size: size, time: time)

                // Subtle vignette
                let vignetteGradient = Gradient(colors: [
                    .clear,
                    Color.black.opacity(0.4)
                ])
                context.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .radialGradient(vignetteGradient,
                                          center: CGPoint(x: size.width / 2, y: size.height / 2),
                                          startRadius: size.width * 0.3,
                                          endRadius: size.width * 0.8)
                )
            }
        }
    }

    private func drawCaustics(context: GraphicsContext, size: CGSize, time: Double) {
        let causticCount = 8
        for i in 0..<causticCount {
            let offset = Double(i) * 1.2
            let x = size.width * 0.5 + CGFloat(sin(time * 0.4 + offset) * 150)
            let y = size.height * 0.3 + CGFloat(cos(time * 0.3 + offset) * 80)
            let radius = CGFloat(100 + sin(time * 0.6 + offset) * 40)

            var ctx = context
            ctx.opacity = 0.05 + sin(time * 0.5 + offset) * 0.025
            ctx.blendMode = .screen

            let gradient = Gradient(colors: theme.causticColors + [.clear])
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - radius, y: y - radius,
                                       width: radius * 2, height: radius * 1.5)),
                with: .radialGradient(gradient,
                                      center: CGPoint(x: x, y: y),
                                      startRadius: 0,
                                      endRadius: radius)
            )
        }
    }

    private func drawParticles(context: GraphicsContext, size: CGSize, time: Double) {
        let particleCount = 35
        for i in 0..<particleCount {
            let seed = Double(i) * 2.7
            let x = (sin(seed * 3.1 + time * 0.15) * 0.5 + 0.5) * size.width
            let y = ((seed * 0.73).truncatingRemainder(dividingBy: 1.0)) * size.height
            let adjustedY = y + CGFloat(sin(time * 0.4 + seed) * 30)
            let particleSize = CGFloat(2.0 + sin(seed) * 1.5)
            let alpha = 0.2 + sin(time * 1.0 + seed * 2) * 0.15

            let color = theme.particleColors[i % theme.particleColors.count].opacity(alpha)

            var ctx = context
            ctx.blendMode = .screen

            let particleGrad = Gradient(colors: [color, color.opacity(0.5), .clear])
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - particleSize * 2.5, y: adjustedY - particleSize * 2.5,
                                       width: particleSize * 5, height: particleSize * 5)),
                with: .radialGradient(particleGrad,
                                      center: CGPoint(x: x, y: adjustedY),
                                      startRadius: 0,
                                      endRadius: particleSize * 4)
            )
        }
    }
    
    private func drawBubbles(context: GraphicsContext, size: CGSize, time: Double) {
        let bubbleCount = 15
        for i in 0..<bubbleCount {
            let seed = Double(i) * 4.3
            let lifetime = (time * 0.2 + seed).truncatingRemainder(dividingBy: 8.0)
            let progress = lifetime / 8.0
            
            let startX = (sin(seed * 2.7) * 0.5 + 0.5) * size.width
            let x = startX + CGFloat(sin(time * 0.3 + seed) * 15)
            let y = size.height - (progress * size.height * 1.2)
            let bubbleSize = CGFloat(3 + sin(seed) * 2)
            let alpha = (1.0 - progress) * 0.15
            
            var ctx = context
            ctx.opacity = alpha
            ctx.blendMode = .screen
            
            let bubbleGrad = Gradient(colors: [
                Color.white.opacity(0.3),
                theme.primaryAccent.opacity(0.2),
                .clear
            ])
            ctx.fill(
                Path(ellipseIn: CGRect(x: x - bubbleSize, y: y - bubbleSize,
                                       width: bubbleSize * 2, height: bubbleSize * 2)),
                with: .radialGradient(bubbleGrad,
                                      center: CGPoint(x: x, y: y),
                                      startRadius: 0,
                                      endRadius: bubbleSize)
            )
        }
    }
}
