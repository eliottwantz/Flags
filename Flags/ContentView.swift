//
//  ContentView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT
//

import Dependencies
import SQLiteData
import SwiftUI

/// Root: switches between loading / home / playing / finished.
struct ContentView: View {
  @Environment(GameViewModel.self) private var viewModel
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var scenePhase

  // Best per game mode, straight from the database (nil = no games yet).
  @FetchOne(
    GameResult.where { $0.gameMode.eq(GameMode.guessCountry) }.order { $0.score.desc() }.select(\.score).limit(1))
  var bestCountry: Int?
  @FetchOne(GameResult.where { $0.gameMode.eq(GameMode.guessFlag) }.order { $0.score.desc() }.select(\.score).limit(1))
  var bestFlag: Int?

  private var best: Int? {
    switch viewModel.gameMode {
    case .guessCountry: bestCountry
    case .guessFlag: bestFlag
    }
  }

  var body: some View {
    Group {
      switch viewModel.phase {
      case .loading:
        if let error = viewModel.loadError {
          ContentUnavailableView(
            "Could not load flags",
            systemImage: "flag.slash",
            description: Text(error)
          )
        } else {
          ProgressView("Loading flags…")
        }
      case .ready:
        HomeRootView()
          // Opacity only: scaling a NavigationSplitView/NavigationStack in and out
          // made the macOS window adopt a bogus ~50k pt height (Results → Home).
          .transition(.opacity)
      case .playing:
        if let question = viewModel.question, let timerSession = viewModel.timerSession {
          GameView(
            question: question,
            gameMode: viewModel.gameMode,
            lastResult: viewModel.lastResult,
            timerSession: timerSession,
            score: viewModel.score,
            best: best,
            language: viewModel.language,
            onAnswer: { viewModel.answer($0) },
            onQuit: { viewModel.quit() }
          )
          .transition(.opacity)
        } else {
          ProgressView("Loading flags…")
        }
      case .finished:
        ResultView(
          score: viewModel.score,
          rounds: viewModel.rounds,
          best: best,
          gameMode: viewModel.gameMode,
          roundLog: viewModel.roundLog,
          language: viewModel.language,
          onReplay: { viewModel.playAgain() },
          goHome: { viewModel.phase = .ready }
        )
        .transition(.opacity)
      }
    }
    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8), value: viewModel.phase)
    .environment(\.locale, viewModel.language.locale)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    #if os(macOS)
      .frame(minWidth: 760, minHeight: 600)
    #endif
    .task { viewModel.load() }
    .onChange(of: scenePhase) { _, newPhase in
      if newPhase == .active {
        viewModel.reconcileTimer()
      }
    }
  }
}

#Preview(
  traits: .dependencies {
    try $0.bootstrapDatabase()
  }
) {
  ContentView()
    .environment(GameViewModel())
}
