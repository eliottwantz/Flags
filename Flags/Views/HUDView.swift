//  HUDView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// Top bar: quit, countdown bar, seconds, score and best.
/// `TimelineView` only refreshes presentation; `GameTimer` owns expiration
/// and emits the state-changing event.
struct HUDView: View {
  let timerSession: GameTimer.Session
  let score: Int
  let best: Int?
  let onQuit: () -> Void

  #if os(macOS)
    private let scoreFont: Font = .system(size: 34, weight: .heavy, design: .rounded)
    private let timeFont: Font = .title2.monospacedDigit().bold()
  #else
    private let scoreFont: Font = .system(size: 28, weight: .heavy, design: .rounded)
    private let timeFont: Font = .headline.monospacedDigit()
  #endif

  var body: some View {
    VStack(spacing: 10) {
      HStack(spacing: 12) {
        Button(action: onQuit) {
          Label("Quit game", systemImage: "xmark")
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .frame(width: 22, height: 22)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .tint(.secondary)
        .foregroundStyle(.primary)
        .keyboardShortcut(.cancelAction)
        .help(Text("Quit game (Esc)"))

        TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { context in
          let timer = timerSession.snapshot(at: context.date)
          HStack(spacing: 10) {
            TimeBar(fraction: timer.total > 0 ? timer.remaining / timer.total : 0, isUrgent: timer.isUrgent)
            Text("\(timer.seconds)s")
              .font(timeFont)
              .foregroundStyle(timer.isUrgent ? Color.wrongInk : .primary)
              .contentTransition(.numericText(countsDown: true))
              .animation(.default, value: timer.seconds)
              .frame(minWidth: 40, alignment: .trailing)
          }
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(Text("Time left: \(timer.seconds) seconds"))
        }
      }

      HStack(alignment: .firstTextBaseline) {
        Text("\(score)")
          .font(scoreFont)
          .monospacedDigit()
          .contentTransition(.numericText())
          .animation(.default, value: score)
          .accessibilityLabel(Text("Score: \(score)"))
        Spacer()
        if let best {
          Label {
            Text("Best \(best)")
          } icon: {
            Image(systemName: "trophy.fill")
              .foregroundStyle(Color.medalGold)
          }
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.secondary)
          .monospacedDigit()
        }
      }
    }
  }
}

/// Countdown capsule. Custom instead of `ProgressView` so it keeps the accent
/// color in an inactive macOS window.
private struct TimeBar: View {
  let fraction: Double
  let isUrgent: Bool

  var body: some View {
    Capsule()
      .fill(Color.surfaceStrong)
      .overlay(alignment: .leading) {
        GeometryReader { proxy in
          Capsule()
            .fill(isUrgent ? Color.red : Color.accentColor)
            .frame(width: max(0, min(1, fraction)) * proxy.size.width)
        }
      }
      .clipShape(.capsule)
      .frame(height: 8)
      .animation(.default, value: isUrgent)
  }
}

#Preview("Full time") {
  HUDView(timerSession: GameTimer().makeSession(), score: 0, best: nil, onQuit: {})
    .padding()
}

#Preview("Urgent") {
  HUDView(timerSession: GameTimer().makeSession(duration: 8), score: 7, best: 13, onQuit: {})
    .padding()
}
