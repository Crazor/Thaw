//
//  ScreenCornersTests.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import CoreGraphics
import Testing
@testable import Thaw

@MainActor
@Suite("Screen corners")
struct ScreenCornersTests {
    /// A display left of the main one, so the frames can't lean on a zero origin.
    private let screen = CGRect(x: -1512, y: 0, width: 1512, height: 982)

    @Test("Each screen corner gets a square of the radius in that corner")
    func screenCornerFrames() {
        #expect(ScreenCorners.screenCornerFrame(.topLeft, radius: 10, in: screen) == CGRect(x: -1512, y: 972, width: 10, height: 10))
        #expect(ScreenCorners.screenCornerFrame(.topRight, radius: 10, in: screen) == CGRect(x: -10, y: 972, width: 10, height: 10))
        #expect(ScreenCorners.screenCornerFrame(.bottomLeft, radius: 10, in: screen) == CGRect(x: -1512, y: 0, width: 10, height: 10))
        #expect(ScreenCorners.screenCornerFrame(.bottomRight, radius: 10, in: screen) == CGRect(x: -10, y: 0, width: 10, height: 10))
    }

    @Test("Corners below the menu bar hang from the bar's bottom edge")
    func belowMenuBarFrames() {
        let left = ScreenCorners.belowMenuBarCornerFrame(.topLeft, radius: 12, menuBarHeight: 37, in: screen)
        let right = ScreenCorners.belowMenuBarCornerFrame(.topRight, radius: 12, menuBarHeight: 37, in: screen)
        #expect(left == CGRect(x: -1512, y: 933, width: 12, height: 12))
        #expect(right == CGRect(x: -12, y: 933, width: 12, height: 12))
        #expect(left.maxY == screen.maxY - 37)
    }
}
