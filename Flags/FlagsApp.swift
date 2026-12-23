//
//  FlagsApp.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT
//

import SQLiteData
import SwiftUI

@main
struct FlagsApp: App {
  @State private var viewModel = GameViewModel()

  init() {
    try! prepareDependencies {
      try $0.bootstrapDatabase()
    }
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environment(viewModel)
    }
    #if os(macOS)
      .defaultSize(width: 1100, height: 780)
    #endif
    .commands {
      CommandMenu("Game") {
        ForEach(GameMode.allCases) { mode in
          Button {
            viewModel.start(mode: mode)
          } label: {
            Text(mode.title)
          }
          .keyboardShortcut(KeyEquivalent(mode.shortcutDigit), modifiers: .command)
          .disabled(viewModel.phase == .loading || viewModel.phase == .playing)
        }
        Divider()
        Button("Quit Game") {
          viewModel.quit()
        }
        .disabled(viewModel.phase != .playing)
      }
    }

    #if os(macOS)
      Settings {
        SettingsView()
          .environment(viewModel)
          .environment(\.locale, viewModel.language.locale)
      }
    #endif
  }
}
