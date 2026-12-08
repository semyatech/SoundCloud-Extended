import SwiftUI

/// SoundCloud-style waveform scrubber: vertical bars showing loudness peaks,
/// played part highlighted, with drag-to-seek and a subtle mirrored reflection.
struct WaveformSeekBar: View {
    let samples: [Float]
    let currentTime: TimeInterval
    let duration: TimeInterval
    var accent: Color = .white
    var isPlaying: Bool = false
    var barHeight: CGFloat = 54
    var barWidth: CGFloat = 3
    var barSpacing: CGFloat = 2
    let onScrubChanged: (TimeInterval) -> Void
    let onScrubEnded: (TimeInterval) -> Void

    @State private var isHovering = false
    @State private var hoverX: CGFloat? = nil
    @State private var dragProgress: Double? = nil

    private var progress: Double {
        if let dragProgress { return dragProgress }
        guard duration > 0 else { return 0 }
        return min(1, max(0, currentTime / duration))
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let count = max(1, Int(width / (barWidth + barSpacing)))
            let bars = resample(samples, to: count)

            ZStack(alignment: .leading) {
                Canvas { context, size in
                    let upperHeight = size.height * 0.68
                    let baseline = upperHeight
                    let playedX = size.width * progress
                    let hoverLimit = hoverX ?? -1

                    for i in 0..<bars.count {
                        let x = CGFloat(i) * (barWidth + barSpacing)
                        let amp = CGFloat(max(0.06, bars[i]))
                        let h = max(2, amp * upperHeight)

                        let isPlayed = x + barWidth <= playedX
                        let isHoverPreview = !isPlayed && x <= hoverLimit

                        let color: Color
                        if isPlayed {
                            color = accent
                        } else if isHoverPreview {
                            color = accent.opacity(0.55)
                        } else {
                            color = Color.white.opacity(0.32)
                        }

                        // Main bar (above baseline)
                        let top = CGRect(x: x, y: baseline - h, width: barWidth, height: h)
                        context.fill(
                            Path(roundedRect: top, cornerRadius: barWidth / 2),
                            with: .color(color)
                        )

                        // Mirrored reflection (below baseline), SoundCloud-like
                        let reflectionH = h * 0.38
                        let bottom = CGRect(x: x, y: baseline + 1.5, width: barWidth, height: reflectionH)
                        context.fill(
                            Path(roundedRect: bottom, cornerRadius: barWidth / 2),
                            with: .color(color.opacity(isPlayed ? 0.38 : 0.16))
                        )
                    }
                }
                .frame(width: width, height: barHeight)
                .shadow(color: accent.opacity(isPlaying ? 0.35 : 0.0), radius: 8)
                .animation(.easeInOut(duration: 0.3), value: isPlaying)

                // Playhead
                Capsule()
                    .fill(Color.white)
                    .frame(width: 2, height: barHeight)
                    .shadow(color: .black.opacity(0.35), radius: 2)
                    .offset(x: max(0, min(width - 2, width * progress - 1)))
                    .opacity(duration > 0 ? 1 : 0)

                // Hover time tooltip
                if isHovering, let hoverX, duration > 0 {
                    let t = duration * Double(min(1, max(0, hoverX / width)))
                    Text(formatTime(t))
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.55), in: Capsule())
                        .offset(x: min(max(0, hoverX - 18), width - 40), y: -barHeight / 2 - 12)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: width, height: barHeight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let p = min(1, max(0, Double(value.location.x / width)))
                        dragProgress = p
                        onScrubChanged(p * duration)
                    }
                    .onEnded { value in
                        let p = min(1, max(0, Double(value.location.x / width)))
                        dragProgress = nil
                        onScrubEnded(p * duration)
                    }
            )
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHovering = true
                    hoverX = location.x
                case .ended:
                    isHovering = false
                    hoverX = nil
                }
            }
        }
        .frame(height: barHeight)
    }

    /// Resamples source peaks to the number of bars that fit, taking the max of each bucket
    /// so loud peaks stay visible. Falls back to a gentle placeholder while loading.
    private func resample(_ source: [Float], to count: Int) -> [Float] {
        guard !source.isEmpty else {
            return (0..<count).map { i in
                let x = Float(i) / Float(max(1, count))
                return 0.22 + 0.10 * sin(x * 28) * sin(x * 7 + 1)
            }
        }
        if source.count == count { return source }
        var result: [Float] = []
        result.reserveCapacity(count)
        let ratio = Double(source.count) / Double(count)
        for i in 0..<count {
            let start = Int(Double(i) * ratio)
            let end = min(source.count, max(start + 1, Int(Double(i + 1) * ratio)))
            let slice = source[start..<end]
            let peak = slice.max() ?? 0
            let avg = slice.reduce(0, +) / Float(slice.count)
            result.append(peak * 0.65 + avg * 0.35)
        }
        return result
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
