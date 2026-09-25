//  FlagAnswerButton.swift
//  Flags
//
//  Created by Eliott Wantz on 21/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// One of the 6 tappable flag answers for Guess-the-Flag mode.
struct FlagAnswerButton: View {
  let assetName: String
  let accessibilityName: String
  let state: AnswerButton.State
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(assetName)
        .resizable()
        .scaledToFit()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 10))
        #if os(macOS)
          .padding()
        #else
          .padding(4)
        #endif
        .background(tint, in: RoundedRectangle(cornerRadius: 14))
        .overlay {
          RoundedRectangle(cornerRadius: 14)
            .strokeBorder(border, lineWidth: state == .idle ? 2 : 3)
        }
    }
    .buttonStyle(AnswerButtonStylePreserving())
    .disabled(state != .idle)
    .opacity(state == .dimmed ? 0.55 : 1)
    .accessibilityLabel("\(accessibilityName) flag")
  }

  private var tint: Color {
    switch state {
    case .idle:
      #if os(iOS)
        Color(.systemBackground)
      #else
        Color(NSColor.windowBackgroundColor)
      #endif
    case .correct: .green
    case .wrong: .red
    case .dimmed: .gray
    }
  }

  private var border: Color {
    switch state {
    case .idle: Color.secondary.opacity(0.4)
    case .correct: .green
    case .wrong: .red
    case .dimmed: .gray.opacity(0.5)
    }
  }
}

/// Plain style preserving feedback colors when disabled.
private struct AnswerButtonStylePreserving: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .opacity(configuration.isPressed ? 0.8 : 1)
  }
}

#Preview("4 states") {
  LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
    FlagAnswerButton(assetName: "fr", accessibilityName: "France", state: .idle, action: {})
    FlagAnswerButton(assetName: "fr", accessibilityName: "France", state: .correct, action: {})
    FlagAnswerButton(assetName: "fr", accessibilityName: "France", state: .wrong, action: {})
    FlagAnswerButton(assetName: "fr", accessibilityName: "France", state: .dimmed, action: {})
  }
  .padding()
}
