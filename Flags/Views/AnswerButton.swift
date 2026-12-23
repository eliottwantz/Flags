//  AnswerButton.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// One of the 6 tappable country names. Narrow input: title + state, no ViewModel.
///
/// The verdict lives on the buttons (green = right answer, red = your pick) so the
/// flag itself is never tinted: red/green frames get lost on flags with red or
/// green borders.
struct AnswerButton: View {
  let title: String
  let state: State
  /// Digit shown as a key cap (macOS), matching the `1`–`6` keyboard shortcuts.
  var shortcutHint: Int? = nil
  let action: () -> Void

  enum State: Equatable {
    case idle
    case correct
    case wrong
    case dimmed
  }

  var body: some View {
    Button(action: action) {
      Text(title)
        #if os(iOS)
          .font(.body.weight(.semibold))
        #else
          .font(.title3.weight(.semibold))
        #endif
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, shortcutHint == nil ? 12 : 36)
        .foregroundStyle(foreground)
        .background(fill, in: .rect(cornerRadius: 14))
        .overlay(alignment: .leading) {
          if let shortcutHint, state == .idle {
            KeyCap(digit: shortcutHint)
              .padding(.leading, 12)
          }
        }
        .overlay(alignment: .trailing) {
          if let icon {
            Image(systemName: icon)
              .font(.body.weight(.bold))
              .foregroundStyle(foreground)
              .padding(.trailing, 12)
              .transition(.scale.combined(with: .opacity))
          }
        }
        .contentShape(.rect(cornerRadius: 14))
    }
    // Custom style so `.disabled` blocks taps without the system graying out
    // the green/red verdict.
    .buttonStyle(AnswerButtonStyle())
    .disabled(state != .idle)
    .opacity(state == .dimmed ? 0.4 : 1)
    .animation(.spring(response: 0.3, dampingFraction: 0.75), value: state)
  }

  private var fill: Color {
    switch state {
    case .idle, .dimmed: .surface
    case .correct: .green
    case .wrong: .red
    }
  }

  private var foreground: Color {
    switch state {
    case .idle, .dimmed: .primary
    case .correct: Color.green.contrastingText()
    case .wrong: Color.red.contrastingText()
    }
  }

  private var icon: String? {
    switch state {
    case .correct: "checkmark"
    case .wrong: "xmark"
    case .idle, .dimmed: nil
    }
  }
}

/// Small keyboard key hint, e.g. "1".
struct KeyCap: View {
  let digit: Int

  var body: some View {
    Text(verbatim: String(digit))
      .font(.caption.monospacedDigit().weight(.semibold))
      .foregroundStyle(.secondary)
      .padding(.horizontal, 6)
      .padding(.vertical, 2)
      .overlay {
        RoundedRectangle(cornerRadius: 4)
          .strokeBorder(.secondary.opacity(0.5), lineWidth: 1)
      }
      .accessibilityHidden(true)
  }
}

private struct AnswerButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.97 : 1)
      .brightness(configuration.isPressed ? -0.05 : 0)
      .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
  }
}

#Preview("4 states") {
  VStack(spacing: 10) {
    AnswerButton(title: "France", state: .idle, shortcutHint: 1, action: {})
    AnswerButton(title: "France", state: .correct, action: {})
    AnswerButton(title: "France", state: .wrong, action: {})
    AnswerButton(title: "France", state: .dimmed, action: {})
  }
  .padding()
}

#Preview("Long") {
  LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 10)], spacing: 10) {
    AnswerButton(title: "Sainte-Hélène, Ascension et Tristan da Cunha", state: .idle, action: {})
    AnswerButton(title: "France", state: .idle, action: {})
    AnswerButton(title: "France", state: .correct, action: {})
    AnswerButton(title: "Sainte-Hélène, Ascension et Tristan da Cunha", state: .idle, action: {})
    AnswerButton(title: "France", state: .wrong, action: {})
    AnswerButton(title: "France", state: .dimmed, action: {})
  }
  .padding()
}
