//  ResultView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// End-of-game screen: score, accuracy, comparison with best, missed flags, replay.
struct ResultView: View {
  let score: Int
  let rounds: Int
  let best: Int?
  let gameMode: GameMode
  let roundLog: [RoundRecord]
  let language: AppLanguage
  let onReplay: () -> Void
  let goHome: () -> Void

  /// `best` already includes the game that just got saved.
  private var isNewBest: Bool { score > 0 && score >= (best ?? 0) }
  private var accuracy: Double { rounds > 0 ? Double(score) / Double(rounds) : 0 }
  private var missed: [RoundRecord] { roundLog.filter { !$0.isCorrect } }

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var scoreAppeared = false
  @State private var medallionAppeared = false
  @State private var controlsAppeared = false

  var body: some View {
    ScrollView {
      VStack(spacing: 18) {
        VStack(spacing: 4) {
          Text("Time's up!")
            .font(isNewBest ? .headline : .largeTitle.bold())
            .foregroundStyle(isNewBest ? .secondary : .primary)
          Text(gameMode.title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }

        if isNewBest {
          Text("New Record!")
            .font(.system(size: 40, weight: .black, design: .rounded))
            .foregroundStyle(
              LinearGradient(colors: [.yellow, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .shadow(color: .orange.opacity(scoreAppeared ? 0.5 : 0), radius: 18)
            .scaleEffect(scoreAppeared ? 1 : 0.4)
            .opacity(scoreAppeared ? 1 : 0)
          TrophyMedallion(appeared: medallionAppeared)
        }

        HStack(spacing: 24) {
          Text("\(score)")
            .font(.system(size: 80, weight: .black, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(
              isNewBest
                ? AnyShapeStyle(LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom))
                : AnyShapeStyle(.primary)
            )
            .accessibilityLabel(Text("Score: \(score)"))
          if rounds > 0 {
            AccuracyRing(accuracy: accuracy)
          }
        }
        .scaleEffect(scoreAppeared ? 1 : 0.8)
        .opacity(scoreAppeared ? 1 : 0)

        if rounds > 0 {
          RoundsSeenText(rounds: rounds, mode: gameMode)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }

        if !isNewBest, let best, best > score {
          BestComparison(score: score, best: best)
            .opacity(controlsAppeared ? 1 : 0)
        }

        MissedSection(missed: missed, rounds: rounds, language: language)
          .opacity(controlsAppeared ? 1 : 0)
          .offset(y: controlsAppeared ? 0 : 12)
      }
      .frame(maxWidth: 560)
      .padding()
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
    .safeAreaInset(edge: .bottom) {
      ViewThatFits {
        HStack(spacing: 12) { buttons }
        VStack(spacing: 10) { buttons }
      }
      .frame(maxWidth: 560)
      .padding()
      .frame(maxWidth: .infinity)
      .background(.bar)
      .opacity(controlsAppeared ? 1 : 0)
    }
    .sensoryFeedback(.success, trigger: medallionAppeared)
    .onAppear(perform: animateIn)
  }

  @ViewBuilder
  private var buttons: some View {
    Button(action: onReplay) {
      Label("Play again", systemImage: "arrow.clockwise")
        .font(.headline)
        .frame(maxWidth: .infinity)
    }
    .buttonStyle(.borderedProminent)
    .foregroundStyle(Color.accentColor.contrastingText())
    .controlSize(.large)
    .keyboardShortcut(.defaultAction)

    Button(action: goHome) {
      Label("Home", systemImage: "house")
        .font(.headline)
        .frame(maxWidth: .infinity)
    }
    .buttonStyle(.bordered)
    .foregroundStyle(.primary)
    .controlSize(.large)
    .keyboardShortcut(.cancelAction)
  }

  private func animateIn() {
    if reduceMotion {
      scoreAppeared = true
      medallionAppeared = true
      controlsAppeared = true
    } else if isNewBest {
      withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.1)) { scoreAppeared = true }
      withAnimation(.spring(response: 0.7, dampingFraction: 0.5).delay(0.35)) { medallionAppeared = true }
      withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.8)) { controlsAppeared = true }
    } else {
      withAnimation(.spring(response: 0.4, dampingFraction: 0.8).delay(0.05)) { scoreAppeared = true }
      withAnimation(.spring(response: 0.45, dampingFraction: 0.85).delay(0.2)) { controlsAppeared = true }
    }
  }
}

/// "25 flags seen" / "18 countries seen", with plural variants in the catalog.
struct RoundsSeenText: View {
  let rounds: Int
  let mode: GameMode

  var body: some View {
    switch mode {
    case .guessCountry: Text("\(rounds) flags seen")
    case .guessFlag: Text("\(rounds) countries seen")
    }
  }
}

/// Circular accuracy gauge.
struct AccuracyRing: View {
  let accuracy: Double

  var body: some View {
    ZStack {
      Circle()
        .stroke(Color.surfaceStrong, lineWidth: 8)
      Circle()
        .trim(from: 0, to: max(0, min(1, accuracy)))
        .stroke(Color.green, style: StrokeStyle(lineWidth: 8, lineCap: .round))
        .rotationEffect(.degrees(-90))
      Text(accuracy, format: .percent.precision(.fractionLength(0)))
        .font(.headline.monospacedDigit())
    }
    .frame(width: 72, height: 72)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("Accuracy"))
    .accessibilityValue(Text(accuracy, format: .percent.precision(.fractionLength(0))))
  }
}

/// Progress toward the personal best.
private struct BestComparison: View {
  let score: Int
  let best: Int

  var body: some View {
    VStack(spacing: 8) {
      Text("\(best - score) short of your best (\(best))")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
      Capsule()
        .fill(Color.surfaceStrong)
        .overlay(alignment: .leading) {
          GeometryReader { proxy in
            Capsule()
              .fill(Color.accentColor)
              .frame(width: proxy.size.width * Double(score) / Double(max(best, 1)))
          }
        }
        .clipShape(.capsule)
        .frame(height: 8)
        .accessibilityHidden(true)
    }
  }
}

/// List of missed questions: right answer, and what was picked instead.
struct MissedSection: View {
  let missed: [RoundRecord]
  let rounds: Int
  let language: AppLanguage

  var body: some View {
    if rounds > 0 && missed.isEmpty {
      Label("Perfect run, no mistakes!", systemImage: "checkmark.seal.fill")
        .font(.headline)
        .foregroundStyle(Color.correctInk)
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.surface, in: .rect(cornerRadius: 16))
    } else if !missed.isEmpty {
      VStack(alignment: .leading, spacing: 0) {
        Text("Missed (\(missed.count))")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.secondary)
          .padding(.bottom, 6)
        ForEach(missed) { round in
          MissedRow(round: round, language: language)
          if round.id != missed.last?.id {
            Divider()
          }
        }
      }
      .padding(14)
      .background(Color.surface, in: .rect(cornerRadius: 16))
    }
  }
}

struct MissedRow: View {
  let round: RoundRecord
  let language: AppLanguage

  var body: some View {
    HStack(spacing: 12) {
      FlagThumbnail(assetName: round.answer.assetName)
      VStack(alignment: .leading, spacing: 2) {
        Text(round.answer.displayName(for: language))
          .font(.headline)
        Text("You picked \(round.picked.displayName(for: language))")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      FlagThumbnail(assetName: round.picked.assetName)
        .opacity(0.55)
        .accessibilityHidden(true)
    }
    .padding(.vertical, 8)
    .accessibilityElement(children: .combine)
  }
}

/// Small flag fitted inside a fixed 3:2 box.
struct FlagThumbnail: View {
  let assetName: String
  var width: CGFloat = 44

  var body: some View {
    Image(assetName)
      .resizable()
      .scaledToFit()
      .clipShape(.rect(cornerRadius: 3))
      .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
      .frame(width: width, height: width * 2 / 3)
      .accessibilityHidden(true)
  }
}

/// Popping gold trophy with pulsing rings.
private struct TrophyMedallion: View {
  let appeared: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      if !reduceMotion {
        ExpandingRing(appeared: appeared, diameter: 120, duration: 1.6)
        ExpandingRing(appeared: appeared, diameter: 150, duration: 2.2)
      }
      GoldTrophyCup(appeared: appeared)
    }
    .frame(height: 150)
    .frame(maxWidth: .infinity)
  }
}

/// Victory trophy rendered as brushed gold by a stitchable Metal shader,
/// with a slow travelling specular sheen (frozen when Reduce Motion is on).
private struct GoldTrophyCup: View {
  let appeared: Bool

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    GeometryReader { proxy in
      TimelineView(.animation(minimumInterval: reduceMotion ? nil : 1.0 / 30.0)) { timeline in
        let time =
          reduceMotion
          ? 0.25
          : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) / 5
        Image(systemName: "trophy.fill")
          .font(.system(size: 56))
          .foregroundStyle(.white)
          .colorEffect(
            ShaderLibrary.trophyGold(
              .float(Float(time)),
              .float(Float(proxy.size.width)),
              .float(Float(proxy.size.height))
            )
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
    .frame(width: 96, height: 96)
    .shadow(color: .yellow.opacity(appeared ? 0.7 : 0), radius: 26)
    .scaleEffect(appeared ? 1 : 0.2)
    .rotationEffect(.degrees(appeared ? 0 : -25))
    .accessibilityHidden(true)
  }
}

/// Endlessly expanding + fading pulse ring.
private struct ExpandingRing: View {
  let appeared: Bool
  let diameter: CGFloat
  let duration: Double

  var body: some View {
    Circle()
      .stroke(
        LinearGradient(colors: [.yellow, .orange.opacity(0.2)], startPoint: .top, endPoint: .bottom),
        lineWidth: 3
      )
      .frame(width: diameter, height: diameter)
      .opacity(appeared ? 1 : 0)
      .phaseAnimator([0.0, 1.0]) { content, phase in
        content.scaleEffect(0.85 + 0.25 * phase).opacity(0.8 - 0.8 * phase)
      } animation: { _ in
        .easeOut(duration: duration).repeatForever(autoreverses: false)
      }
  }
}

private let previewRounds: [RoundRecord] = {
  let gu = Country(code: "GU", code3: "GUM", nameEN: "Guam", nameFR: "Guam", emoji: nil)
  let mx = Country(code: "MX", code3: "MEX", nameEN: "Mexico", nameFR: "Mexique", emoji: nil)
  let td = Country(code: "TD", code3: "TCD", nameEN: "Chad", nameFR: "Tchad", emoji: nil)
  let ro = Country(code: "RO", code3: "ROU", nameEN: "Romania", nameFR: "Roumanie", emoji: nil)
  let fr = Country(code: "FR", code3: "FRA", nameEN: "France", nameFR: "France", emoji: nil)
  return [
    RoundRecord(position: 0, answer: fr, picked: fr),
    RoundRecord(position: 1, answer: gu, picked: mx),
    RoundRecord(position: 2, answer: td, picked: ro),
  ]
}()

#Preview("New best") {
  ResultView(
    score: 12, rounds: 15, best: 12, gameMode: .guessCountry, roundLog: previewRounds, language: .english,
    onReplay: {}, goHome: {})
}

#Preview("No new best") {
  ResultView(
    score: 7, rounds: 10, best: 13, gameMode: .guessFlag, roundLog: previewRounds, language: .french,
    onReplay: {}, goHome: {})
}
