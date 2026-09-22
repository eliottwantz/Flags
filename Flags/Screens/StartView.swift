//  StartView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import Dependencies
import SQLiteData
import SwiftUI

/// Main menu: title, rules, language toggle, best scores, entry to game modes.
struct StartView: View {
  let bestCountry: Int?
  let bestFlag: Int?
  let language: AppLanguage
  let onLanguage: (AppLanguage) -> Void
  let onSelect: (GameMode) -> Void

  var body: some View {
    NavigationStack {
      VStack(spacing: 20) {
        Text(verbatim: "🏳️")
          .font(.system(size: 64))
          .accessibilityHidden(true)
        Text("Guess the Flags")
          .font(.largeTitle.bold())
        Text("Pick a game mode. Guess as many as you can in 1 minute.")
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)

        Picker(
          "Language",
          selection: Binding(
            get: { language },
            set: { onLanguage($0) }
          )
        ) {
          ForEach(AppLanguage.allCases) { lang in
            Text(lang.label).tag(lang)
          }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 240)

        NavigationLink(value: Destination.gameModes) {
          Label("Choose game", systemImage: "gamecontroller.fill")
            .font(.title3.bold())
            .frame(maxWidth: 240)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(.accentColor)
        .foregroundStyle(.accent.contrastingText())

        if let bestCountry, bestCountry > 0, let bestFlag, bestFlag > 0 {
          HStack(spacing: 16) {
            Text("Country Best: \(bestCountry)")
            Text("Flag Best: \(bestFlag)")
          }
          .font(.headline)
          .foregroundStyle(.secondary)
          .monospacedDigit()
        } else if let best = [bestCountry, bestFlag].compactMap({ $0 }).max(), best > 0 {
          Text("Best: \(best)")
            .font(.headline)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      .padding()
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          NavigationLink(value: Destination.history) {
            Label("Recent games", systemImage: "clock")
          }
        }
      }
      .navigationDestination(for: Destination.self) { destination in
        switch destination {
        case .history:
          HistoryView()
        case .gameModes:
          GameModeSelectionView(
            bestCountry: bestCountry,
            bestFlag: bestFlag,
            onSelect: onSelect
          )
        }
      }
    }
  }
}

enum Destination: Hashable {
  case history
  case gameModes
}

#Preview(
  "First launch",
  traits: .dependencies {
    try $0.bootstrapDatabase()
  }
) {
  StartView(bestCountry: nil, bestFlag: nil, language: .english, onLanguage: { _ in }, onSelect: { _ in })
}

#Preview(
  "Returning player",
  traits: .dependencies {
    try $0.bootstrapDatabase()
  }
) {
  StartView(bestCountry: 13, bestFlag: 9, language: .french, onLanguage: { _ in }, onSelect: { _ in })
}
