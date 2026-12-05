//
//  ScreenCornersSection.swift
//  Project: Thaw
//
//  Copyright (Thaw) © 2026 Toni Förster
//  Licensed under the GNU GPLv3

import SwiftUI
import ThawUI

/// The Appearance pane's Screen corners section. Corners are global across displays,
/// unlike the per-appearance and per-Space menu bar look.
struct ScreenCornersSection: View {
    @Bindable var corners: AppearanceSettings

    var body: some View {
        ThawSection {
            Text("Screen corners")
        } content: {
            Toggle("Round screen corners", isOn: $corners.roundScreenCorners)
                .settingsSearchAnchor("appearance.roundScreenCorners")
            Toggle("Round corners below the menu bar", isOn: $corners.roundCornersBelowMenuBar)
                .settingsSearchAnchor("appearance.roundCornersBelowMenuBar")
            if corners.roundScreenCorners || corners.roundCornersBelowMenuBar {
                LabeledContent("Radius") {
                    ThawSlider(value: $corners.screenCornerRadius, in: 4 ... 24, step: 1) {
                        Text("\(Int(corners.screenCornerRadius)) pt").monospacedDigit()
                    }.frame(maxWidth: 360)
                }
            }
        } footer: {
            VStack(alignment: .leading, spacing: ThawSpacing.compact) {
                Text("Draws black over the corners of every display, so they look rounded.")
                Text("Corners below the menu bar suit a black menu bar: windows and the wallpaper look set into a black frame.")
            }
        }
    }
}
