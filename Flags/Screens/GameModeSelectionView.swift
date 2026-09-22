//  GameModeSelectionView.swift
//  Flags
//
//  Created by Eliott Wantz on 21/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// Pushed from the main menu: pick "Guess the Country" or "Guess the Flag".
struct GameModeSelectionView: View {
  let bestCountry: Int?
  let bestFlag: Int?
  let onSelect: (GameMode) -> Void

  var body: some View {
    VStack {
      ForEach(GameMode.allCases) { mode in
        Button {
          onSelect(mode)
        } label: {
          HStack(spacing: 14) {
            Image(systemName: mode.systemImage)
              .font(.title2)
              .foregroundStyle(.accent)
              .frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
              Text(mode.title)
                .font(.headline)
                .foregroundStyle(.primary)
              Text(mode.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
              Text(mode.rules)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
              if let best = best(for: mode), best > 0 {
                Text("Best: \(best)")
                  .font(.caption.bold())
                  .foregroundStyle(.secondary)
                  .monospacedDigit()
              }
              Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
            }
          }
          .padding(.vertical, 6)
        }
        .accessibilityLabel("\(mode.title). \(mode.description)")
        .accessibilityHint("Starts a 1 minute game.")
      }
    }
    .frame(maxWidth: 720)
    .navigationTitle("Choose game")
    .toolbarTitleDisplayMode(.inline)
  }

  private func best(for mode: GameMode) -> Int? {
    switch mode {
    case .guessCountry: bestCountry
    case .guessFlag: bestFlag
    }
  }
}

#Preview {
  NavigationStack {
    GameModeSelectionView(bestCountry: 13, bestFlag: nil, onSelect: { _ in })
  }
}
