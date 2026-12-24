import SwiftUI

@main
struct SakinahApp: App {
    var body: some Scene {
        WindowGroup {
            VStack(spacing: 14) {
                ApertureMark()
                    .stroke(Color(red: 224/255, green: 164/255, blue: 88/255),
                            style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                Text("Sakinah")
                    .font(.system(.largeTitle, design: .serif))
                Text("Installation check · Build 1")
                    .font(.footnote)
            }
            .multilineTextAlignment(.center)
            .padding()
            .foregroundStyle(Color(red: 242/255, green: 237/255, blue: 227/255))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 16/255, green: 22/255, blue: 20/255).ignoresSafeArea())
            .preferredColorScheme(.dark)
        }
    }
}

private struct ApertureMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for step in 0..<3 {
            let inset = CGFloat(step) * 0.13
            let points = [
                CGPoint(x: 0.10 + inset, y: 0.78),
                CGPoint(x: 0.10 + inset, y: 0.46 + inset * 0.38),
                CGPoint(x: 0.50, y: 0.12 + inset),
                CGPoint(x: 0.90 - inset, y: 0.46 + inset * 0.38),
                CGPoint(x: 0.90 - inset, y: 0.78)
            ]
            path.addLines(points.map {
                CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height)
            })
        }
        return path
    }
}
