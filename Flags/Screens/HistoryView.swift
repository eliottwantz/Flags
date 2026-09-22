//  HistoryView.swift
//  Flags
//
//  Created by Eliott Wantz on 20/09/2026.
//  SPDX-License-Identifier: MIT

import Dependencies
import Foundation
import SQLiteData
import SwiftUI

/// Dedicated history screen, synced via CloudKit so iOS and macOS show the same list.
/// Results are separated per game mode with a filter picker.
struct HistoryView: View {
  @FetchAll(GameResult.order { $0.playedAt.desc() }.limit(100)) var allRecent
  @FetchAll(GameResult.order { ($0.score.desc(), $0.rounds, $0.playedAt.desc()) }.limit(20)) var allBest
  @FetchOne(GameResult.count()) var totalCount = 0
  @FetchOne(GameResult.where { $0.gameMode.eq(GameMode.guessCountry) }.count()) var countryCount = 0
  @FetchOne(GameResult.where { $0.gameMode.eq(GameMode.guessFlag) }.count()) var flagCount = 0

  @State private var filter: GameModeFilter = .all

  private var recentResults: [GameResult] {
    let filtered: [GameResult]
    switch filter {
    case .all: filtered = allRecent
    case .guessCountry: filtered = allRecent.filter { $0.gameMode == .guessCountry }
    case .guessFlag: filtered = allRecent.filter { $0.gameMode == .guessFlag }
    }
    return Array(filtered.prefix(20))
  }

  private var bestResults: [GameResult] {
    let filtered: [GameResult]
    switch filter {
    case .all: filtered = allBest
    case .guessCountry: filtered = allBest.filter { $0.gameMode == .guessCountry }
    case .guessFlag: filtered = allBest.filter { $0.gameMode == .guessFlag }
    }
    return Array(filtered.prefix(5))
  }

  private var countForFilter: Int {
    switch filter {
    case .all: totalCount
    case .guessCountry: countryCount
    case .guessFlag: flagCount
    }
  }

  var body: some View {
    Group {
      if recentResults.isEmpty && bestResults.isEmpty {
        ContentUnavailableView(
          "No games yet",
          systemImage: "clock",
          description: Text("Play your first minute!")
        )
      } else {
        List {
          BestGamesSection(results: bestResults)
          RecentGamesSection(results: recentResults)
        }
      }
    }
    .frame(maxWidth: 720)
    .navigationTitle("History (\(countForFilter) total)")
    .toolbarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .principal) {
        Picker("Mode", selection: $filter) {
          ForEach(GameModeFilter.allCases) { mode in
            Text(mode.title).tag(mode)
          }
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 280)
      }
    }
    .navigationDestination(for: GameResult.self) { result in
      GameResultDetailView(result: result)
    }
  }
}

enum GameModeFilter: String, Sendable, CaseIterable, Identifiable {
  case all
  case guessCountry
  case guessFlag

  var id: String { rawValue }

  var title: String {
    switch self {
    case .all: "All"
    case .guessCountry: "Country"
    case .guessFlag: "Flag"
    }
  }
}

struct RecentGamesSection: View {
  let results: [GameResult]

  var body: some View {
    Section("Recent games") {
      ForEach(results) { result in
        NavigationLink(value: result) {
          GameResultRow(result: result)
        }
      }
    }
  }
}

struct BestGamesSection: View {
  let results: [GameResult]

  var body: some View {
    Section("Best games") {
      ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
        NavigationLink(value: result) {
          GameResultRankRow(rank: index + 1, result: result)
        }
      }
    }
  }
}

struct GameResultRow: View {
  let result: GameResult

  var body: some View {
    VStack {
      HStack {
        GameModeBadge(mode: result.gameMode)
        Text(result.playedAt, style: .date)
          .font(.subheadline)
        Text(result.playedAt, style: .time)
          .font(.subheadline)
          .foregroundStyle(.secondary)
        Spacer()
        Text("\(result.score) pts")
          .font(.subheadline.bold())
          .monospacedDigit()
        Text("· \(result.rounds) seen")
          .font(.caption)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "\(result.gameMode.title): scored \(result.score) out of \(result.rounds) on \(result.playedAt.formatted())"
    )
  }
}

struct GameResultRankRow: View {
  let rank: Int
  let result: GameResult

  private var rankColor: Color {
    switch rank {
    case 1: .medalGold
    case 2: .medalSilver
    case 3: .medalBronze
    default: .secondary
    }
  }

  var body: some View {
    VStack {
      HStack {
        Text("\(rank)")
          .font(.subheadline.bold())
          .foregroundStyle(rankColor)
          .monospacedDigit()
          .frame(minWidth: 24, alignment: .leading)
        GameModeBadge(mode: result.gameMode)
        Text(result.playedAt, style: .date)
          .font(.subheadline)
        Spacer()
        Text("\(result.score) pts")
          .font(.subheadline.bold())
          .monospacedDigit()
        Text("· \(result.rounds) seen")
          .font(.caption)
          .foregroundStyle(.secondary)
          .monospacedDigit()
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "\(result.gameMode.title), rank \(rank), scored \(result.score) out of \(result.rounds) on \(result.playedAt.formatted())"
    )
  }
}

struct GameModeBadge: View {
  let mode: GameMode

  var body: some View {
    Text(mode.shortTitle)
      .font(.caption2.bold())
      .textCase(.uppercase)
      .padding(.horizontal, 6)
      .padding(.vertical, 2)
      .background(.secondary.opacity(0.15), in: .capsule)
      .foregroundStyle(.secondary)
  }
}

#Preview(
  "History",
  traits: .dependencies {
    try $0.bootstrapDatabase()
    try $0.defaultDatabase.write { db in
      try db.seed {
        GameResult(
          id: UUID(0),
          playedAt: Date().addingTimeInterval(-3600),
          score: 12,
          rounds: 15,
          durationSeconds: 60,
          gameMode: .guessCountry
        )
        GameResult(
          id: UUID(1),
          playedAt: Date().addingTimeInterval(-7200),
          score: 7,
          rounds: 10,
          durationSeconds: 60,
          gameMode: .guessFlag
        )
      }
    }
  }
) {
  NavigationStack {
    HistoryView()
  }
}

#Preview(
  "No history",
  traits: .dependencies {
    try $0.bootstrapDatabase()
  }
) {
  NavigationStack {
    HistoryView()
  }
}
