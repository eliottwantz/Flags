//  GameView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// Playing screen.
/// - `.guessCountry`: flag stage, 6 country names below.
/// - `.guessFlag`: country name prompt, 6 flags below.
struct GameView: View {
  let question: GameQuestion
  let gameMode: GameMode
  let lastResult: AnswerResult?
  let timerSession: GameTimer.Session
  let score: Int
  let best: Int?
  let language: AppLanguage
  let onAnswer: (Country) -> Void
  let onQuit: () -> Void

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var wrongTrigger: String {
    if case .wrong(let picked, _) = lastResult { picked.id } else { "" }
  }

  #if os(macOS)
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)
    private let contentMaxWidth: CGFloat = 1080
    private let boardGridSpacing: CGFloat = 20
    private let boardInnerPadding: CGFloat = 28
    private let showsKeyHints = true
  #else
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)
    private let contentMaxWidth: CGFloat = 720
    private let boardGridSpacing: CGFloat = 14
    private let boardInnerPadding: CGFloat = 16
    private let showsKeyHints = false
  #endif

  var body: some View {
    VStack(spacing: 14) {
      HUDView(timerSession: timerSession, score: score, best: best, onQuit: onQuit)
        .padding([.top, .horizontal])
        .frame(maxWidth: contentMaxWidth)

      switch gameMode {
      case .guessCountry:
        guessCountryBoard
      case .guessFlag:
        guessFlagBoard
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: question)
    .sensoryFeedback(.success, trigger: score)
    .sensoryFeedback(.error, trigger: wrongTrigger)
  }

  // MARK: - Guess the Country

  private var guessCountryBoard: some View {
    VStack(spacing: 12) {
      FlagCardView(assetName: question.answer.assetName)
        .id(question.answer.id)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
        .shake(trigger: wrongTrigger, enabled: !reduceMotion)
        .layoutPriority(1)

      AnswerFeedbackLine(result: lastResult, language: language)

      LazyVGrid(columns: columns, spacing: 10) {
        ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
          AnswerButton(
            title: country.displayName(for: language),
            state: state(for: country),
            shortcutHint: showsKeyHints ? index + 1 : nil,
            action: { onAnswer(country) }
          )
          .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [])
        }
      }
      .frame(maxWidth: 960)
    }
    .padding([.horizontal, .bottom])
    .frame(maxWidth: contentMaxWidth)
  }

  // MARK: - Guess the Flag

  @ViewBuilder
  private var guessFlagBoard: some View {
    VStack(spacing: 4) {
      Text("Find the flag of")
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)

      Text(question.answer.displayName(for: language))
        #if os(macOS)
          .font(.system(size: 48, weight: .bold))
        #else
          .font(.system(size: 34, weight: .bold))
        #endif
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.7)
        .id(question.answer.id)
        .transition(reduceMotion ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
        .shake(trigger: wrongTrigger, enabled: !reduceMotion)
        .accessibilityLabel(Text("Country to guess: \(question.answer.displayName(for: language))"))
    }
    .padding(.horizontal)

    LazyVGrid(columns: columns, spacing: boardGridSpacing) {
      ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
        FlagAnswerButton(
          assetName: country.assetName,
          name: country.displayName(for: language),
          state: state(for: country),
          action: { onAnswer(country) }
        )
        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [])
      }
    }
    .padding(boardInnerPadding)
    .background(Color.surface, in: .rect(cornerRadius: 24))
    .frame(maxWidth: contentMaxWidth)
    .padding(.horizontal)
  }

  private func state(for country: Country) -> AnswerButton.State {
    switch lastResult {
    case nil:
      return .idle
    case .correct(let picked):
      if country == question.answer { return .correct }
      return picked == country ? .correct : .dimmed
    case .wrong(let picked, let correct):
      if country == picked { return .wrong }
      if country == correct { return .correct }
      return .dimmed
    }
  }
}

private extension View {
  /// Short horizontal shake, replayed whenever `trigger` changes.
  func shake(trigger: String, enabled: Bool) -> some View {
    modifier(ShakeEffect(trigger: trigger, enabled: enabled))
  }
}

private struct ShakeEffect: ViewModifier {
  let trigger: String
  let enabled: Bool

  func body(content: Content) -> some View {
    content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { content, value in
      content.offset(x: enabled ? value : 0)
    } keyframes: { _ in
      KeyframeTrack {
        LinearKeyframe(0, duration: 0.05)
        LinearKeyframe(-10, duration: 0.05)
        LinearKeyframe(10, duration: 0.05)
        LinearKeyframe(-6, duration: 0.05)
        LinearKeyframe(0, duration: 0.05)
      }
    }
  }
}

private func previewQuestion() -> GameQuestion {
  let answer = Country(code: "VU", code3: "VUT", nameEN: "Vanuatu", nameFR: "Vanuatu", emoji: "🇻🇺")
  let names = ["Suriname", "Netherlands", "Kuwait", "Botswana", "Tajikistan", "Vanuatu"]
  let options = zip(["SR", "NL", "KW", "BW", "TJ", "VU"], names).map { code, name in
    Country(code: code, code3: nil, nameEN: name, nameFR: name, emoji: nil)
  }
  return GameQuestion(answer: answer, options: options)
}

#Preview("Guess country idle") {
  GameView(
    question: previewQuestion(),
    gameMode: .guessCountry,
    lastResult: nil,
    timerSession: GameTimer().makeSession(duration: 32),
    score: 7,
    best: 13,
    language: .french,
    onAnswer: { _ in },
    onQuit: {}
  )
}

#Preview("Guess flag wrong") {
  let question = previewQuestion()
  GameView(
    question: question,
    gameMode: .guessFlag,
    lastResult: .wrong(picked: question.options[0], correct: question.answer),
    timerSession: GameTimer().makeSession(duration: 8),
    score: 7,
    best: 13,
    language: .french,
    onAnswer: { _ in },
    onQuit: {}
  )
}
