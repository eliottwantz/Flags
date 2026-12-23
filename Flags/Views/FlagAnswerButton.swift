//  FlagAnswerButton.swift
//  Flags
//
//  Created by Eliott Wantz on 21/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// One of the 6 tappable flag answers for Guess-the-Flag mode.
///
/// Flags render at their natural aspect ("as is": no clipping, no rounded
/// corners, no per-flag border in idle). Uniformity comes from a fixed 3:2
/// cell strut — every cell is identical, each flag is centered and scaled to
/// fit inside it with a 10pt inset. Separation from the screen background is
/// owned by the board panel in `GameView`. The verdict is a 12px rounded
/// plate behind the single picked/revealed flag (green/red, like
/// `AnswerButton`'s tint). Once answered, every tile reveals its country name
/// so a miss teaches you the flags you confused.
struct FlagAnswerButton: View {
  let assetName: String
  let name: String
  let state: AnswerButton.State
  let action: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Button(action: action) {
      VStack(spacing: 6) {
      ZStack {
        // Invisible strut: forces every cell to the exact same 3:2 box,
        // regardless of the flag's intrinsic ratio (CH 1:1, NP tall, UZ 2:1…).
        Color.clear
          .aspectRatio(3 / 2, contentMode: .fit)

        // Verdict plate behind the single flag. Clear in idle/dimmed so the
        // flag shows as-is; green/red on correct/wrong like AnswerButton.
        RoundedRectangle(cornerRadius: 12)
          .fill(plate)
          .shadow(color: .black.opacity(plateShadowOpacity), radius: 8, y: 4)

        Image(assetName)
          .resizable()
          .scaledToFit()
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .padding(10)
          .shadow(color: .black.opacity(flagShadowOpacity), radius: 6, y: 3)
          .opacity(state == .dimmed ? 0.35 : 1)
          .saturation(state == .dimmed ? 0.3 : 1)
          .scaleEffect(scale)
      }
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
      .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.7), value: state)
      .overlay(alignment: .topTrailing) {
        FeedbackBadge(state: state)
          .padding(8)
      }

        // Reserved line: hidden while idle so revealing it never shifts the grid.
        Text(name)
          #if os(macOS)
            .font(.callout.weight(.semibold))
          #else
            .font(.footnote.weight(.semibold))
          #endif
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .foregroundStyle(nameColor)
          .opacity(state == .idle ? 0 : 1)
          .accessibilityHidden(true)
      }
    }
    .buttonStyle(FlagPressStyle())
    .disabled(state != .idle)
    .accessibilityLabel(Text("\(name) flag"))
    .accessibilityAddTraits(state == .idle ? .isButton : [])
  }

  private var scale: CGFloat {
    switch state {
    case .idle: 1
    case .correct: reduceMotion ? 1 : 1.045
    case .wrong: 1
    case .dimmed: 0.98
    }
  }

  private var nameColor: Color {
    switch state {
    case .idle, .dimmed: .secondary
    case .correct: .correctInk
    case .wrong: .wrongInk
    }
  }

  private var plate: Color {
    switch state {
    case .idle, .dimmed: .clear
    case .correct: .green
    case .wrong: .red
    }
  }

  private var plateShadowOpacity: Double {
    switch state {
    case .idle, .dimmed: 0
    case .correct, .wrong: 0.25
    }
  }

  private var flagShadowOpacity: Double {
    switch state {
    case .idle: 0.28
    case .dimmed: 0.12
    case .correct, .wrong: 0
    }
  }
}

/// Floating check / cross badge. Sits over the cell corner, never on the flag art itself.
private struct FeedbackBadge: View {
  let state: AnswerButton.State
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    switch state {
    case .idle, .dimmed:
      EmptyView()
    case .correct:
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(.white, .green)
        .badgeChrome(reduceMotion: reduceMotion)
    case .wrong:
      Image(systemName: "xmark.circle.fill")
        .foregroundStyle(.white, .red)
        .badgeChrome(reduceMotion: reduceMotion)
    }
  }
}

/// Badge chrome (size, halo, shadow, transition). Applied per-icon — never to
/// the empty idle/dimmed case, or the halo would render as a stray white dot.
private struct BadgeChrome: ViewModifier {
  let reduceMotion: Bool

  func body(content: Content) -> some View {
    content
      .font(.system(size: 28, weight: .semibold))
      // White halo so the badge reads crisply on the tinted plate.
      .background(Circle().fill(.white).padding(-3))
      .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
      .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
  }
}

private extension View {
  func badgeChrome(reduceMotion: Bool) -> some View {
    modifier(BadgeChrome(reduceMotion: reduceMotion))
  }
}

/// Press feedback without touching flag rendering.
private struct FlagPressStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .brightness(configuration.isPressed ? -0.06 : 0)
      .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
  }
}

#Preview("6 flags — uniform cells") {
  LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
    FlagAnswerButton(assetName: "ae", name: "UAE", state: .idle, action: {})
    FlagAnswerButton(assetName: "cn", name: "China", state: .idle, action: {})
    FlagAnswerButton(assetName: "ch", name: "Switzerland", state: .idle, action: {})
    FlagAnswerButton(assetName: "np", name: "Nepal", state: .idle, action: {})
    FlagAnswerButton(assetName: "uz", name: "Uzbekistan", state: .idle, action: {})
    FlagAnswerButton(assetName: "ky", name: "Cayman Islands", state: .idle, action: {})
  }
  .padding(16)
  .background(.brown, in: RoundedRectangle(cornerRadius: 24))
  .padding()
}

#Preview("4 states") {
  LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
    FlagAnswerButton(assetName: "fr", name: "France", state: .idle, action: {})
    FlagAnswerButton(assetName: "fr", name: "France", state: .correct, action: {})
    FlagAnswerButton(assetName: "fr", name: "France", state: .wrong, action: {})
    FlagAnswerButton(assetName: "fr", name: "France", state: .dimmed, action: {})
  }
  .padding(16)
  .background(.brown, in: RoundedRectangle(cornerRadius: 24))
  .padding()
}
