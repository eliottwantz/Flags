//  HomeView.swift
//  Flags
//
//  Created by Eliott Wantz on 23/12/2026.
//  SPDX-License-Identifier: MIT

import Dependencies
import SQLiteData
import SwiftUI

/// Aggregated per-mode numbers shown on the home cards and sidebar.
struct ModeStats: Equatable {
  var best = 0
  var average: Double = 0
  var count = 0

  init(results: some Sequence<GameResult>) {
    var total = 0
    for result in results {
      count += 1
      total += result.score
      best = max(best, result.score)
    }
    average = count > 0 ? Double(total) / Double(count) : 0
  }

  /// Consecutive days with at least one game, ending today (or yesterday, so a
  /// streak isn't lost before you've had a chance to play today).
  static func streak(of dates: some Sequence<Date>, calendar: Calendar = .current, now: Date = .now) -> Int {
    let days = Set(dates.map { calendar.startOfDay(for: $0) })
    var day = calendar.startOfDay(for: now)
    if !days.contains(day) {
      guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day), days.contains(yesterday) else {
        return 0
      }
      day = yesterday
    }
    var streak = 0
    while days.contains(day) {
      streak += 1
      guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
      day = previous
    }
    return streak
  }
}

/// Root once flags are loaded: sidebar (Play / History) on macOS,
/// a navigation stack on iOS.
struct HomeRootView: View {
  @Environment(GameViewModel.self) private var viewModel

  @FetchAll(GameResult.order { $0.playedAt.desc() }) private var results

  #if os(macOS)
    @State private var selection: SidebarItem? = .play
  #endif

  private func stats(for mode: GameMode) -> ModeStats {
    ModeStats(results: results.lazy.filter { $0.gameMode == mode })
  }

  private var streak: Int {
    ModeStats.streak(of: results.lazy.map(\.playedAt))
  }

  var body: some View {
    #if os(macOS)
      NavigationSplitView {
        List(selection: $selection) {
          Label("Play", systemImage: "play.fill")
            .tag(SidebarItem.play)
          Label("History", systemImage: "clock")
            .badge(results.count)
            .tag(SidebarItem.history)

          Section("Modes") {
            ForEach(GameMode.allCases) { mode in
              Button {
                viewModel.start(mode: mode)
              } label: {
                Label(mode.shortTitle, systemImage: mode.systemImage)
              }
              .buttonStyle(.plain)
              .badge(stats(for: mode).best)
              .help(Text("Start \(Text(mode.title))"))
            }
          }
        }
        .navigationSplitViewColumnWidth(min: 170, ideal: 200, max: 260)
      } detail: {
        NavigationStack {
          switch selection {
          case .history:
            HistoryView()
          case .play, nil:
            home
          }
        }
      }
    #else
      NavigationStack {
        home
          .toolbar {
            ToolbarItem(placement: .primaryAction) {
              NavigationLink(value: HomeDestination.history) {
                Label("History", systemImage: "clock")
              }
            }
            ToolbarItem(placement: .primaryAction) {
              LanguageMenu()
            }
          }
          .navigationDestination(for: HomeDestination.self) { destination in
            switch destination {
            case .history: HistoryView()
            }
          }
      }
    #endif
  }

  private var home: some View {
    HomeView(
      countryStats: stats(for: .guessCountry),
      flagStats: stats(for: .guessFlag),
      streak: streak,
      sampleCountryName: viewModel.country(code: "CI")?.displayName(for: viewModel.language) ?? "Côte d'Ivoire",
      onSelect: { viewModel.start(mode: $0) }
    )
  }
}

enum SidebarItem: Hashable {
  case play
  case history
}

enum HomeDestination: Hashable {
  case history
}

/// Home: the game modes are the first thing you see, one tap to play.
struct HomeView: View {
  let countryStats: ModeStats
  let flagStats: ModeStats
  let streak: Int
  let sampleCountryName: String
  let onSelect: (GameMode) -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        VStack(alignment: .leading, spacing: 6) {
          #if os(macOS)
            // The window title is tiny on macOS; give Home a real heading.
            Text("Flags")
              .font(.largeTitle.bold())
          #endif
          Text("One minute. Six choices. How many can you get?")
            .font(.title3)
            .foregroundStyle(.secondary)
          if streak >= 2 {
            Label {
              Text("\(streak)-day streak")
            } icon: {
              Image(systemName: "flame.fill")
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.orange)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.orange.opacity(0.14), in: .capsule)
          }
        }

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 16)], spacing: 16) {
          ModeCard(mode: .guessCountry, stats: countryStats, action: { onSelect(.guessCountry) }) {
            HStack(spacing: 8) {
              ForEach(["fr", "jp", "br"], id: \.self) { FlagThumbnail(assetName: $0, width: 54) }
            }
          }
          ModeCard(mode: .guessFlag, stats: flagStats, action: { onSelect(.guessFlag) }) {
            Text(sampleCountryName)
              .font(.title.bold())
              .lineLimit(1)
              .minimumScaleFactor(0.6)
              .frame(height: 36, alignment: .leading)
          }
        }
      }
      .frame(maxWidth: 900, alignment: .leading)
      .padding()
      .frame(maxWidth: .infinity)
    }
    .navigationTitle("Flags")
  }
}

/// Large tappable card: illustration, title, description, stats, Play.
private struct ModeCard<Header: View>: View {
  let mode: GameMode
  let stats: ModeStats
  let action: () -> Void
  @ViewBuilder let header: Header

  var body: some View {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 12) {
        header
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text(mode.title)
            .font(.title3.bold())
            .foregroundStyle(.primary)
          Text(mode.description)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        HStack {
          Group {
            if stats.count > 0 {
              Label {
                Text("Best \(stats.best) · avg \(stats.average, format: .number.precision(.fractionLength(0)))")
              } icon: {
                Image(systemName: "trophy.fill").foregroundStyle(Color.medalGold)
              }
            } else {
              Text("No games yet")
            }
          }
          .font(.footnote.weight(.semibold))
          .foregroundStyle(.secondary)
          .monospacedDigit()

          Spacer()

          #if os(macOS)
            Text(verbatim: "⌘\(mode.shortcutDigit)")
              .font(.footnote.weight(.semibold))
              .foregroundStyle(.secondary)
          #endif
          Label("Play", systemImage: "play.fill")
            .font(.subheadline.bold())
            .foregroundStyle(Color.accentColor.contrastingText())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.accentColor, in: .capsule)
        }
      }
      .padding(18)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color.surface, in: .rect(cornerRadius: 22))
      .contentShape(.rect(cornerRadius: 22))
    }
    .buttonStyle(CardPressStyle())
    .accessibilityElement(children: .combine)
    .accessibilityHint(Text("Starts a one-minute game"))
  }
}

private struct CardPressStyle: ButtonStyle {
  func makeBody(configuration: ButtonStyleConfiguration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed ? 0.98 : 1)
      .brightness(configuration.isPressed ? -0.03 : 0)
      .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
  }
}

/// Language picker. A toolbar menu on iOS; the macOS Settings window uses `LanguagePicker`.
struct LanguageMenu: View {
  var body: some View {
    Menu {
      LanguagePicker()
    } label: {
      Label("Language", systemImage: "globe")
    }
  }
}

struct LanguagePicker: View {
  @Environment(GameViewModel.self) private var viewModel

  var body: some View {
    @Bindable var viewModel = viewModel
    Picker("Language", selection: $viewModel.language) {
      ForEach(AppLanguage.allCases) { language in
        Text(verbatim: language.label).tag(language)
      }
    }
  }
}

#if os(macOS)
  /// ⌘, window.
  struct SettingsView: View {
    var body: some View {
      Form {
        LanguagePicker()
      }
      .formStyle(.grouped)
      .frame(width: 380)
      .fixedSize()
    }
  }
#endif

#Preview(
  "Home",
  traits: .dependencies {
    try $0.bootstrapDatabase()
  }
) {
  NavigationStack {
    HomeView(
      countryStats: ModeStats(results: [GameResult(id: UUID(0), score: 27, rounds: 28)]),
      flagStats: ModeStats(results: []),
      streak: 4,
      sampleCountryName: "Côte d'Ivoire",
      onSelect: { _ in }
    )
  }
}
