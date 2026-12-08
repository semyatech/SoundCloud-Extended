import AppKit
import SwiftUI

@MainActor
private final class HorizontalScrollCoordinator {
    static let shared = HorizontalScrollCoordinator()

    private enum GestureLock: Equatable {
        case none
        case verticalPage
        case horizontalCarousel(ObjectIdentifier)
    }

    private let dwellDelay: TimeInterval = 0.30
    private let verticalLockCooldown: TimeInterval = 0.45

    private let scrollViews = NSHashTable<NSScrollView>.weakObjects()
    private var eventMonitor: Any?

    private weak var hoveredScrollView: NSScrollView?
    private var hoverDwellStartTime: TimeInterval = 0
    private var hoverOuterScrollOriginY: CGFloat = 0
    private var lastMouseWindowPoint: NSPoint?

    private var lastVerticalScrollTime: TimeInterval = 0
    private weak var activeHorizontalScrollView: NSScrollView?
    private var lastHorizontalScrollTime: TimeInterval = 0
    private var gestureLock: GestureLock = .none

    func register(_ scrollView: NSScrollView) {
        scrollViews.add(scrollView)
        ensureMonitorInstalled()
    }

    func unregister(_ scrollView: NSScrollView) {
        scrollViews.remove(scrollView)
        if hoveredScrollView === scrollView {
            hoveredScrollView = nil
        }
        if activeHorizontalScrollView === scrollView {
            activeHorizontalScrollView = nil
        }
    }

    private func ensureMonitorInstalled() {
        guard eventMonitor == nil else { return }
        eventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDragged, .scrollWheel]
        ) { [weak self] event in
            guard let self else { return event }
            return self.handleEvent(event)
        }
    }

    private func handleEvent(_ event: NSEvent) -> NSEvent? {
        switch event.type {
        case .mouseMoved, .leftMouseDragged:
            handleMouseMove(event)
            return event
        case .scrollWheel:
            return handleScrollWheel(event)
        default:
            return event
        }
    }

    private func handleMouseMove(_ event: NSEvent) {
        guard let window = event.window, window.attachedSheet == nil else { return }
        let point = event.locationInWindow
        if let prev = lastMouseWindowPoint {
            let movedDistance = hypot(point.x - prev.x, point.y - prev.y)
            guard movedDistance >= 1.5 else { return }
        }

        lastMouseWindowPoint = point
        let now = ProcessInfo.processInfo.systemUptime

        if let target = scrollableHorizontalView(in: window, at: point) {
            hoveredScrollView = target
            hoverDwellStartTime = now
            hoverOuterScrollOriginY = outerVerticalScrollOriginY(for: target)
        } else {
            hoveredScrollView = nil
        }
    }

    private func handleScrollWheel(_ event: NSEvent) -> NSEvent? {
        guard let window = event.window, window.attachedSheet == nil else { return event }

        let now = ProcessInfo.processInfo.systemUptime
        let dy = event.scrollingDeltaY
        let dx = event.scrollingDeltaX
        let isPhased = event.phase != [] || event.momentumPhase != []

        if !isPhased || event.phase == .mayBegin || event.phase == .began {
            gestureLock = .none
        }

        if gestureLock == .verticalPage {
            lastVerticalScrollTime = now
            if event.phase == .cancelled || event.momentumPhase == .ended {
                gestureLock = .none
            }
            return event
        }

        if case .horizontalCarousel(let lockedID) = gestureLock {
            if let sv = scrollView(with: lockedID, in: window), abs(dy) > abs(dx), abs(dy) > 0.05 {
                _ = scrollHorizontally(sv, with: event, now: now, consumeAtEdge: true)
                if event.phase == .cancelled || event.momentumPhase == .ended {
                    gestureLock = .none
                }
                return nil
            }
            if event.phase == .cancelled || event.momentumPhase == .ended {
                gestureLock = .none
            }
            return event
        }

        guard abs(dy) > abs(dx), abs(dy) > 0.05 else {
            return event
        }

        guard let target = scrollableHorizontalView(in: window, at: event.locationInWindow) else {
            lastVerticalScrollTime = now
            if isPhased && event.momentumPhase == [] {
                gestureLock = .verticalPage
            }
            return event
        }

        // Never hijack momentum that did not start on this carousel
        if event.momentumPhase != [] {
            lastVerticalScrollTime = now
            return event
        }

        // Verify cursor moved onto this carousel and the outer page hasn't scrolled underneath it
        let currentOuterY = outerVerticalScrollOriginY(for: target)
        if hoveredScrollView === target, abs(currentOuterY - hoverOuterScrollOriginY) > 1.0 {
            hoveredScrollView = nil
        }

        let isContinuingSameCarousel = (activeHorizontalScrollView === target && now - lastHorizontalScrollTime < verticalLockCooldown)
        let hasStoppedOnCarousel = (hoveredScrollView === target && now - hoverDwellStartTime >= dwellDelay)
        let noRecentVerticalScroll = (now - lastVerticalScrollTime >= verticalLockCooldown)

        guard isContinuingSameCarousel || (hasStoppedOnCarousel && noRecentVerticalScroll) else {
            lastVerticalScrollTime = now
            if isPhased {
                gestureLock = .verticalPage
            }
            return event
        }

        let didScroll = scrollHorizontally(target, with: event, now: now, consumeAtEdge: isPhased)
        if didScroll {
            if isPhased {
                gestureLock = .horizontalCarousel(ObjectIdentifier(target))
            }
            return nil
        }

        if isPhased {
            gestureLock = .verticalPage
        }
        lastVerticalScrollTime = now
        return event
    }

    private func scrollHorizontally(
        _ scrollView: NSScrollView,
        with event: NSEvent,
        now: TimeInterval,
        consumeAtEdge: Bool
    ) -> Bool {
        let docWidth = scrollView.documentView?.frame.width ?? scrollView.documentView?.bounds.width ?? 0
        let visibleWidth = scrollView.contentView.bounds.width
        let maxX = max(0, docWidth - visibleWidth)
        guard maxX > 1 else { return false }

        let multiplier: CGFloat = event.hasPreciseScrollingDeltas ? 1.0 : 14.0
        var origin = scrollView.contentView.bounds.origin
        let newX = min(maxX, max(0, origin.x - event.scrollingDeltaY * multiplier))

        if abs(newX - origin.x) < 0.01 {
            return consumeAtEdge
        }

        origin.x = newX
        scrollView.contentView.scroll(to: origin)
        scrollView.reflectScrolledClipView(scrollView.contentView)

        activeHorizontalScrollView = scrollView
        lastHorizontalScrollTime = now
        return true
    }

    private func scrollableHorizontalView(in window: NSWindow, at windowPoint: NSPoint) -> NSScrollView? {
        for sv in scrollViews.allObjects {
            guard sv.window === window, !sv.isHiddenOrHasHiddenAncestor else { continue }
            let localPoint = sv.convert(windowPoint, from: nil)
            guard sv.visibleRect.contains(localPoint) else { continue }
            let docWidth = sv.documentView?.frame.width ?? sv.documentView?.bounds.width ?? 0
            let visibleWidth = sv.contentView.bounds.width
            if docWidth > visibleWidth + 1 {
                return sv
            }
        }
        return nil
    }

    private func scrollView(with id: ObjectIdentifier, in window: NSWindow) -> NSScrollView? {
        for sv in scrollViews.allObjects where ObjectIdentifier(sv) == id && sv.window === window {
            return sv
        }
        return nil
    }

    private func outerVerticalScrollOriginY(for horizontalScrollView: NSScrollView) -> CGFloat {
        horizontalScrollView.enclosingScrollView?.contentView.bounds.origin.y ?? 0
    }
}

private final class HorizontalScrollBridgeNSView: NSView {
    private weak var registeredScrollView: NSScrollView?

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil, let registeredScrollView {
            HorizontalScrollCoordinator.shared.unregister(registeredScrollView)
            self.registeredScrollView = nil
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        registerIfNeeded()
    }

    override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        registerIfNeeded()
    }

    private func registerIfNeeded() {
        guard let window, let scrollView = enclosingScrollView else { return }
        window.acceptsMouseMovedEvents = true
        if registeredScrollView !== scrollView {
            if let old = registeredScrollView {
                HorizontalScrollCoordinator.shared.unregister(old)
            }
            registeredScrollView = scrollView
            HorizontalScrollCoordinator.shared.register(scrollView)
        }
    }
}

private struct HorizontalScrollBridge: NSViewRepresentable {
    func makeNSView(context: Context) -> HorizontalScrollBridgeNSView {
        HorizontalScrollBridgeNSView(frame: .zero)
    }

    func updateNSView(_ nsView: HorizontalScrollBridgeNSView, context: Context) {}
}

extension View {
    func horizontalMouseScroll() -> some View {
        background(
            HorizontalScrollBridge()
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        )
    }
}
