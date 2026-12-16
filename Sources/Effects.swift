import CoreMotion
import SwiftUI

// MARK: - 陀螺仪视差

/// 手机倾斜 → 画面分层位移，产生"这东西是立体的"错觉
final class MotionParallax: ObservableObject {
    @Published var offset: CGSize = .zero
    @Published var roll: Double = 0
    @Published var available = false

    private let manager = CMMotionManager()
    private let queue = OperationQueue()

    init() {}

    func start() {
        guard manager.isDeviceMotionAvailable else {
            available = false
            return
        }
        available = true
        manager.deviceMotionUpdateInterval = 1.0 / 45.0
        queue.qualityOfService = .userInitiated
        manager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let self = self, let m = motion else { return }
            // gravity 分量 → 倾斜角度；限幅避免翻转过猛
            let gx = max(-1.0, min(1.0, m.gravity.x))
            let gy = max(-1.0, min(1.0, m.gravity.y))
            let off = CGSize(width: gx * 14.0, height: (gy + 0.55) * 10.0)
            let r = m.attitude.roll * 0.06
            DispatchQueue.main.async {
                withAnimation(.easeOut(duration: 0.14)) {
                    self.offset = off
                    self.roll = r
                }
            }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
    }

    deinit {
        manager.stopDeviceMotionUpdates()
    }
}

// MARK: - 煤灰粒子

/// 从煤球脚下往上飘的细小尘埃
struct AshParticles: View {
    var size: CGFloat
    var color: Color = Pal.ember
    var count: Int = 20
    /// 0…1，兴奋/进化时更亮更多
    var intensity: Double = 1.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
            Canvas { ctx, canvasSize in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let w = canvasSize.width
                let h = canvasSize.height
                let cx = w / 2
                let baseY = h * 0.46

                for i in 0..<count {
                    let seed = Double(i) * 12.9898
                    let phase = (now * speed(i) + seed).truncatingRemainder(dividingBy: 1.0)
                    // 横向摆动
                    let swayAmp = w * (0.10 + 0.06 * pseudo(i, 1))
                    let sway = sin(now * (0.4 + pseudo(i, 2) * 0.7) + seed) * swayAmp
                    let drift = (pseudo(i, 3) - 0.5) * w * 0.22

                    let x = cx + drift + sway
                    let y = baseY - phase * h * 0.42

                    // 越往上越淡越小
                    let fade = (1.0 - phase)
                    let alpha = fade * fade * (0.35 + pseudo(i, 4) * 0.45) * intensity
                    let r = (0.9 + pseudo(i, 5) * 2.0) * (0.45 + fade * 0.75)

                    // 暖色和冷色随机混
                    let warm = pseudo(i, 6) > 0.35
                    let c = warm ? color : Color(hex: 0x9AA0B8)

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                        with: .color(c.opacity(alpha))
                    )
                }
            }
            .blendMode(.plusLighter)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }

    /// 每颗粒子的速度不同
    private func speed(_ i: Int) -> Double {
        0.06 + pseudo(i, 0) * 0.10
    }

    /// 伪随机（稳定，不会每帧跳变）
    private func pseudo(_ i: Int, _ j: Int) -> Double {
        let v = sin(Double(i) * 127.1 + Double(j) * 311.7) * 43758.5453
        return abs(v - floor(v))
    }
}

// MARK: - 点击波纹

// MARK: - 点击波纹实例

/// 每次点击生成一个，配合 RippleView 播一次动画后自删
struct TapRipple: Identifiable, Equatable {
    let id = UUID()
}

struct RippleView: View {
    var color: Color
    var maxScale: CGFloat = 1.9
    @State private var grow = false
    @State private var fade = false

    var body: some View {
        Circle()
            .stroke(color, lineWidth: 1.4)
            .scaleEffect(grow ? maxScale : 0.35)
            .opacity(fade ? 0 : 0.75)
            .onAppear {
                withAnimation(.easeOut(duration: 0.75)) {
                    grow = true
                    fade = true
                }
            }
            .allowsHitTesting(false)
    }
}

// MARK: - 环境浮尘（大范围背景粒子）

struct AmbientDust: View {
    var count: Int = 26
    var color: Color = .white

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: false)) { timeline in
            Canvas { ctx, size in
                let now = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<count {
                    let seed = Double(i) * 7.321
                    let px = frac(sin(seed) * 43758.5453) * size.width
                    let baseSpeed = 3.0 + frac(sin(seed * 1.7) * 12345.678) * 9.0
                    let py = (frac(sin(seed * 2.3) * 9876.543) * size.height
                              - now * baseSpeed)
                        .truncatingRemainder(dividingBy: size.height)
                    let y = py < 0 ? py + size.height : py

                    let r = 0.5 + frac(sin(seed * 3.1) * 4567.89) * 1.3
                    let a = (0.06 + frac(sin(seed * 4.7) * 8910.11) * 0.16)

                    ctx.fill(
                        Path(ellipseIn: CGRect(x: px, y: y, width: r * 2, height: r * 2)),
                        with: .color(color.opacity(a))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func frac(_ v: Double) -> Double {
        v - floor(v)
    }
}
