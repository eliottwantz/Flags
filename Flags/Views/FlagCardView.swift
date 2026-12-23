//  FlagCardView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// Center flag for Guess-the-Country.
///
/// A fixed 3:2 neutral stage: the layout no longer jumps between square (CH),
/// tall (NP) and wide (QA) flags, and the flag is never tinted by the verdict.
/// The verdict is shown by the answer buttons and `AnswerFeedbackLine`.
struct FlagCardView: View {
  let assetName: String

  var body: some View {
    Color.clear
      .aspectRatio(3 / 2, contentMode: .fit)
      .overlay {
        Image(assetName)
          .resizable()
          .scaledToFit()
          .clipShape(.rect(cornerRadius: 6))
          .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
          .padding(24)
      }
      .background(Color.surface, in: .rect(cornerRadius: 24))
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .accessibilityElement()
      .accessibilityLabel(Text("Flag to guess"))
  }
}

/// One line under the stage: "Correct! +1" or "That was Guam".
/// Always takes the same height so the answers below never move.
struct AnswerFeedbackLine: View {
  let result: AnswerResult?
  let language: AppLanguage

  var body: some View {
    ZStack {
      // Height strut.
      Label("Correct! +1", systemImage: "checkmark.circle.fill").hidden()

      switch result {
      case nil:
        EmptyView()
      case .correct:
        Label("Correct! +1", systemImage: "checkmark.circle.fill")
          .foregroundStyle(Color.correctInk)
          .transition(.scale(scale: 0.8).combined(with: .opacity))
      case .wrong(_, let correct):
        Label {
          Text("That was \(Text(correct.displayName(for: language)).bold())")
        } icon: {
          Image(systemName: "xmark.circle.fill")
        }
        .foregroundStyle(Color.wrongInk)
        .transition(.scale(scale: 0.8).combined(with: .opacity))
      }
    }
    .font(.headline)
    .lineLimit(1)
    .minimumScaleFactor(0.7)
    .animation(.spring(response: 0.3, dampingFraction: 0.75), value: result)
    .accessibilityElement(children: .combine)
  }
}

#Preview("Stage") {
  VStack {
    FlagCardView(assetName: "np")
    AnswerFeedbackLine(result: nil, language: .english)
  }
  .padding(40)
}
