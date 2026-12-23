//  HistoryView.swift
//  Flags
//
//  Created by Eliott Wantz on 20/09/2026.
//  SPDX-License-Identifier: MIT

import Charts
import Dependencies
import Foundation
import SQLiteData
import SwiftUI

/// History & stats, synced via CloudKit so iOS and macOS show the same games.
///
/// Every game appears exactly once (grouped by day on iOS, one table row on
/// macOS). The old screen listed the same `GameResult` in both a "Best" and a
/// "Recent" section, and SwiftUI reused the ranked row for the duplicated id.
struct HistoryView: View {
  @FetchAll(GameResult.order { $0.playedAt.desc() }.limit(500)) private var allResults

  @State private var filter: GameModeFilter = .all
  #if os(macOS)
    @State private var selection: GameResult.ID?
    @State private var opened: GameResult?
    @State private var sortOrder = [KeyPathComparator(\GameResult.playedAt, order: .reverse)]
  #endif

  private var filtered: [GameResult] {
    switch filter {
    case .all: allResults
    case .guessCountry: allResults.filter { $0.gameMode == .guessCountry }
    case .guessFlag: allResults.filter { $0.gameMode == .guessFlag }
    }
  }

  /// Podium rank (1–3) per mode, same ordering as `GameResultDetailView`.
  private var podium: [GameResult.ID: Int] {
    var ranks: [GameResult.ID: Int] = [:]
    for mode in GameMode.allCases {
      let sorted = allResults
        .filter { $0.gameMode == mode }
        .sorted {
          ($0.score, -$0.rounds, $0.playedAt) > ($1.score, -$1.rounds, $1.playedAt)
        }
      for (index, result) in sorted.prefix(3).enumerated() {
        ranks[result.id] = index + 1
      }
    }
    return ranks
  }

  var body: some View {
    Group {
      if allResults.isEmpty {
        ContentUnavailableView(
          "No games yet",
          systemImage: "clock",
          description: Text("Play your first minute!")
        )
      } else {
        content
      }
    }
    .navigationTitle("History")
    #if os(macOS)
      .navigationSubtitle(Text("\(filtered.count) games"))
    #endif
    .toolbar {
      ToolbarItem(placement: .principal) {
        Picker("Mode", selection: $filter) {
          ForEach(GameModeFilter.allCases) { mode in
            Text(mode.title).tag(mode)
          }
        }
        .pickerStyle(.segmented)
        .fixedSize()
      }
    }
  }

  #if os(macOS)
    private var sortedForTable: [GameResult] {
      filtered.sorted(using: sortOrder)
    }

    private var content: some View {
      let podium = podium
      return VStack(spacing: 0) {
        HistorySummary(results: filtered)
          .padding()
        Table(sortedForTable, selection: $selection, sortOrder: $sortOrder) {
          TableColumn("Date", value: \.playedAt) { result in
            Text(result.playedAt, format: .dateTime.day().month().year().hour().minute())
          }
          TableColumn("Mode") { result in
            GameModeBadge(mode: result.gameMode)
          }
          .width(min: 70, ideal: 90)
          TableColumn("Score", value: \.score) { result in
            Text("\(result.score) pts").monospacedDigit().bold()
          }
          .width(min: 60, ideal: 80)
          TableColumn("Accuracy", value: \.accuracy) { result in
            Text(result.accuracy, format: .percent.precision(.fractionLength(0))).monospacedDigit()
          }
          .width(min: 60, ideal: 80)
          TableColumn("Rank") { result in
            if let rank = podium[result.id] {
              MedalText(rank: rank)
            }
          }
          .width(min: 40, ideal: 50)
        }
        .contextMenu(forSelectionType: GameResult.ID.self) { _ in
        } primaryAction: { ids in
          if let id = ids.first { opened = allResults.first { $0.id == id } }
        }
      }
      .navigationDestination(item: $opened) { result in
        GameResultDetailView(result: result)
      }
    }
  #else
    private var content: some View {
      let podium = podium
      let days = Dictionary(grouping: filtered) { Calendar.current.startOfDay(for: $0.playedAt) }
        .sorted { $0.key > $1.key }
      return List {
        Section {
          HistorySummary(results: filtered)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
        ForEach(days, id: \.key) { day, results in
          Section {
            ForEach(results) { result in
              NavigationLink(value: result) {
                GameResultRow(result: result, rank: podium[result.id])
              }
            }
          } header: {
            DayHeader(day: day)
          }
        }
      }
      .navigationDestination(for: GameResult.self) { result in
        GameResultDetailView(result: result)
      }
    }
  #endif
}

enum GameModeFilter: String, Sendable, CaseIterable, Identifiable {
  case all
  case guessCountry
  case guessFlag

  var id: String { rawValue }

  var title: LocalizedStringKey {
    switch self {
    case .all: "All"
    case .guessCountry: "Country"
    case .guessFlag: "Flag"
    }
  }
}

/// Chart of recent scores + record / average / count tiles.
struct HistorySummary: View {
  let results: [GameResult]

  /// Last 20 games, oldest first.
  private var recent: [(index: Int, result: GameResult)] {
    Array(results.prefix(20).reversed().enumerated()).map { ($0.offset, $0.element) }
  }

  private var best: GameResult? {
    results.max { ($0.score, -$0.rounds) < ($1.score, -$1.rounds) }
  }

  private var average: Double {
    results.isEmpty ? 0 : Double(results.map(\.score).reduce(0, +)) / Double(results.count)
  }

  var body: some View {
    VStack(spacing: 12) {
      if recent.count >= 2 {
        VStack(alignment: .leading, spacing: 6) {
          Text("Last \(recent.count) games")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
          Chart(recent, id: \.result.id) { item in
            BarMark(
              x: .value("Game", item.index),
              y: .value("Score", item.result.score)
            )
            .foregroundStyle(item.result.id == best?.id ? Color.orange : Color.accentColor)
            .clipShape(.rect(cornerRadius: 3))
          }
          .chartXAxis(.hidden)
          .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
          }
          .frame(height: 110)
          .accessibilityLabel(Text("Scores of the last \(recent.count) games"))
        }
        .padding(14)
        .background(Color.surface, in: .rect(cornerRadius: 16))
      }

      HStack(spacing: 10) {
        StatTile(title: "Best", systemImage: "trophy.fill", tint: .medalGold) {
          Text("\(best?.score ?? 0)")
        }
        StatTile(title: "Average", systemImage: "chart.bar.fill", tint: .accentColor) {
          Text(average, format: .number.precision(.fractionLength(1)))
        }
        StatTile(title: "Games", systemImage: "gamecontroller.fill", tint: .secondary) {
          Text("\(results.count)")
        }
      }
    }
  }
}

private struct StatTile<Value: View>: View {
  let title: LocalizedStringKey
  let systemImage: String
  let tint: Color
  @ViewBuilder let value: Value

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(title, systemImage: systemImage)
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .symbolRenderingMode(.monochrome)
        .labelStyle(TintedIconLabelStyle(tint: tint))
      value
        .font(.system(.title2, design: .rounded, weight: .heavy))
        .monospacedDigit()
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(12)
    .background(Color.surface, in: .rect(cornerRadius: 14))
    .accessibilityElement(children: .combine)
  }
}

private struct TintedIconLabelStyle: LabelStyle {
  let tint: Color

  func makeBody(configuration: LabelStyleConfiguration) -> some View {
    HStack(spacing: 4) {
      configuration.icon.foregroundStyle(tint)
      configuration.title
    }
  }
}

private struct DayHeader: View {
  let day: Date

  var body: some View {
    if Calendar.current.isDateInToday(day) {
      Text("Today")
    } else if Calendar.current.isDateInYesterday(day) {
      Text("Yesterday")
    } else {
      Text(day, format: .dateTime.weekday(.wide).day().month(.wide))
    }
  }
}

struct GameResultRow: View {
  let result: GameResult
  let rank: Int?

  var body: some View {
    HStack(spacing: 10) {
      GameModeBadge(mode: result.gameMode)
      Text(result.playedAt, format: .dateTime.hour().minute())
        .font(.subheadline)
        .foregroundStyle(.secondary)
      Spacer()
      if let rank {
        MedalText(rank: rank)
      }
      Text("\(result.score) pts")
        .font(.subheadline.bold())
        .monospacedDigit()
      Text(result.accuracy, format: .percent.precision(.fractionLength(0)))
        .font(.caption)
        .foregroundStyle(.secondary)
        .monospacedDigit()
        .frame(minWidth: 36, alignment: .trailing)
    }
    .accessibilityElement(children: .combine)
  }
}

/// 🥇 / 🥈 / 🥉 for podium ranks.
struct MedalText: View {
  let rank: Int

  var body: some View {
    switch rank {
    case 1: Text(verbatim: "🥇").accessibilityLabel(Text("Rank 1"))
    case 2: Text(verbatim: "🥈").accessibilityLabel(Text("Rank 2"))
    case 3: Text(verbatim: "🥉").accessibilityLabel(Text("Rank 3"))
    default: EmptyView()
    }
  }
}

struct GameModeBadge: View {
  let mode: GameMode

  var body: some View {
    Text(mode.shortTitle)
      .font(.caption2.bold())
      .padding(.horizontal, 7)
      .padding(.vertical, 2)
      .background(Color.surfaceStrong, in: .capsule)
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
          id: UUID(0), playedAt: Date().addingTimeInterval(-3600), score: 12, rounds: 15, durationSeconds: 60,
          gameMode: .guessCountry)
        GameResult(
          id: UUID(1), playedAt: Date().addingTimeInterval(-90000), score: 7, rounds: 10, durationSeconds: 60,
          gameMode: .guessFlag)
      }
    }
  }
) {
  NavigationStack {
    HistoryView()
  }
  .environment(GameViewModel())
}
