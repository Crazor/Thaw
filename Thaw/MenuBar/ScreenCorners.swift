//
//  ScreenCorners.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import AppKit
import Combine
import Observation

/// Small black corner panels avoid a fullscreen overlay participating in every menu-bar window walk.
/// Panels ignore the mouse, join all Spaces, and are excluded from Thaw's captures.
/// The screen's own corners stand in for a display's rounded glass, so screenshots leave them
/// out and they show over fullscreen apps too. The ones below the menu bar belong to the bar's
/// look, like its black background, so screenshots show them; a fullscreen app hides the bar
/// they hang from, so they stay out of fullscreen Spaces.
@MainActor
final class ScreenCorners {
    private var appearance: AppearanceSettings?
    private var panels: [NSPanel] = []
    private var observationTask: Task<Void, Never>?
    private var displayObservation: AnyCancellable?

    func performSetup(appearance: AppearanceSettings, displaySettlements: some Publisher<EnvironmentChange, Never>) {
        self.appearance = appearance
        observationTask = Task { @MainActor [weak self, appearance] in
            for await _ in Observations({
                (appearance.roundScreenCorners, appearance.screenCornerRadius, appearance.roundCornersBelowMenuBar)
            }) {
                self?.reconcile()
            }
        }
        // Once per settle, unchanged ones included: a display that drops out and comes back within
        // one settle reads as unchanged, but macOS may have moved its corners in between.
        displayObservation = displaySettlements.sink { [weak self] _ in
            self?.reconcile()
        }
    }

    private func reconcile() {
        removePanels()
        guard let appearance else { return }
        let radius = CGFloat(appearance.screenCornerRadius)
        for screen in NSScreen.screens {
            if appearance.roundScreenCorners {
                for corner in Corner.allCases {
                    let frame = Self.screenCornerFrame(corner, radius: radius, in: screen.frame)
                    panels.append(makePanel(corner, frame: frame, belowMenuBar: false))
                }
            }
            if appearance.roundCornersBelowMenuBar {
                let menuBarHeight = screen.getMenuBarHeightEstimate()
                for corner in [Corner.topLeft, .topRight] {
                    let frame = Self.belowMenuBarCornerFrame(corner, radius: radius, menuBarHeight: menuBarHeight, in: screen.frame)
                    panels.append(makePanel(corner, frame: frame, belowMenuBar: true))
                }
            }
        }
    }

    /// The square in a corner of the screen that a corner panel covers.
    static func screenCornerFrame(_ corner: Corner, radius: CGFloat, in screenFrame: CGRect) -> CGRect {
        let origin = switch corner {
        case .topLeft: CGPoint(x: screenFrame.minX, y: screenFrame.maxY - radius)
        case .topRight: CGPoint(x: screenFrame.maxX - radius, y: screenFrame.maxY - radius)
        case .bottomLeft: CGPoint(x: screenFrame.minX, y: screenFrame.minY)
        case .bottomRight: CGPoint(x: screenFrame.maxX - radius, y: screenFrame.minY)
        }
        return CGRect(origin: origin, size: CGSize(width: radius, height: radius))
    }

    /// The square just under the menu bar, in a top corner, that a panel covers. Only the top
    /// corners have one; the bottom corners are the screen's own.
    static func belowMenuBarCornerFrame(
        _ corner: Corner,
        radius: CGFloat,
        menuBarHeight: CGFloat,
        in screenFrame: CGRect
    ) -> CGRect {
        let underBar = CGRect(
            x: screenFrame.minX,
            y: screenFrame.minY,
            width: screenFrame.width,
            height: screenFrame.height - menuBarHeight
        )
        return screenCornerFrame(corner, radius: radius, in: underBar)
    }

    private func removePanels() {
        for panel in panels {
            panel.unregisterAsMenuBarOverlay()
            panel.orderOut(nil)
        }
        panels.removeAll()
    }

    private func makePanel(_ corner: Corner, frame: CGRect, belowMenuBar: Bool) -> NSPanel {
        // Thaw's item and wallpaper captures read only the bar's strip and named windows, so
        // letting screenshots see the corners below the bar can't leak into them.
        let panel = NSPanel.menuBarOverlay(opaque: false, absorbsClicks: false, sharingType: belowMenuBar ? .readOnly : .none)
        if belowMenuBar {
            // Above windows but under menus, which open over these corners.
            // Left out of fullscreen Spaces, where the bar is hidden.
            panel.collectionBehavior.remove(.fullScreenAuxiliary)
            panel.collectionBehavior.insert(.fullScreenNone)
        } else {
            // Above the menu bar, its menus and full-screen apps, or the corners
            // show square behind them.
            panel.level = .screenSaver
        }
        panel.setFrame(frame, display: false)
        panel.contentView = CornerView(corner: corner)
        panel.orderFrontRegardless()
        panel.registerAsMenuBarOverlay()
        return panel
    }

    enum Corner: CaseIterable {
        case topLeft, topRight, bottomLeft, bottomRight
    }

    /// Black everywhere in its square except a quarter circle cut out of the
    /// side facing the screen's middle.
    private final class CornerView: NSView {
        let corner: Corner

        init(corner: Corner) {
            self.corner = corner
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func draw(_: NSRect) {
            let square = bounds
            let radius = square.width
            let center = switch corner {
            case .topLeft: CGPoint(x: square.maxX, y: square.minY)
            case .topRight: CGPoint(x: square.minX, y: square.minY)
            case .bottomLeft: CGPoint(x: square.maxX, y: square.maxY)
            case .bottomRight: CGPoint(x: square.minX, y: square.maxY)
            }
            let path = NSBezierPath(rect: square)
            path.appendOval(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            path.windingRule = .evenOdd
            NSColor.black.setFill()
            path.fill()
        }
    }
}
