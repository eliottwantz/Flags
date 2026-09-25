//  GameView.swift
//  Flags
//
//  Created by Eliott Wantz on 19/09/2026.
//  SPDX-License-Identifier: MIT

import SwiftUI

/// Playing screen.
/// - `.guessCountry`: flag center, 6 country names below.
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

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var wrongTrigger: String {
    if case .wrong(let picked, _) = lastResult { picked.id } else { "" }
  }

  private var columns: [GridItem] {
    #if os(macOS)
      Array(repeating: .init(.flexible(), spacing: 10), count: 3)
    #else
      Array(repeating: .init(.flexible(), spacing: 10), count: 2)
    #endif
  }

  var body: some View {
    GeometryReader { geometry in
      let compact = geometry.size.height < 700
      VStack(spacing: compact ? 8 : 16) {
        HUDView(timerSession: timerSession, score: score, best: best)
          .padding(.top, compact ? 4 : 8)
          .padding(.horizontal)
          .frame(maxWidth: 720)

        switch gameMode {
        case .guessCountry:
          FlagCardView(assetName: question.answer.assetName, feedback: lastResult)
            .id(question.answer.id)
            .layoutPriority(1)
            .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
            .keyframeAnimator(initialValue: CGFloat(0), trigger: wrongTrigger) { content, value in
              content.offset(x: value)
            } keyframes: { _ in
              KeyframeTrack {
                LinearKeyframe(0, duration: 0.05)
                LinearKeyframe(-10, duration: 0.05)
                LinearKeyframe(10, duration: 0.05)
                LinearKeyframe(-6, duration: 0.05)
                LinearKeyframe(0, duration: 0.05)
              }
            }
            .padding(.horizontal)

          LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
              AnswerButton(
                title: country.displayName(for: language),
                state: state(for: country),
                action: { onAnswer(country) },
              )
              .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
              .accessibilityLabel("\(country.displayName(for: language))")
            }
          }
          .frame(maxWidth: 960)
          .padding()
        case .guessFlag:
          Text(question.answer.displayName(for: language))
            .font(.system(size: compact ? 44 : 70))
            .fontWeight(.bold)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .id(question.answer.id)
            .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
            .keyframeAnimator(initialValue: CGFloat(0), trigger: wrongTrigger) { content, value in
              content.offset(x: value)
            } keyframes: { _ in
              KeyframeTrack {
                LinearKeyframe(0, duration: 0.05)
                LinearKeyframe(-10, duration: 0.05)
                LinearKeyframe(10, duration: 0.05)
                LinearKeyframe(-6, duration: 0.05)
                LinearKeyframe(0, duration: 0.05)
              }
            }
            .padding(.horizontal)
            .accessibilityLabel("Country to guess: \(question.answer.displayName(for: language))")

          LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
              FlagAnswerButton(
                assetName: country.assetName,
                accessibilityName: country.displayName(for: language),
                state: state(for: country),
                action: { onAnswer(country) },
              )
              .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
              .frame(height: max(60, (geometry.size.height - (compact ? 200 : 250)) / 2))
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
          .padding(.horizontal, 10)
          .padding(.bottom, 10)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: question)
    .sensoryFeedback(.success, trigger: score)
    .sensoryFeedback(.error, trigger: wrongTrigger)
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

#Preview("Guess country idle") {
  let answer = Country(code: "VU", code3: "VUT", nameEN: "Vanuatu", nameFR: "Vanuatu", emoji: "🇻🇺")
  let names = ["Suriname", "Netherlands", "Kuwait", "Botswana", "Tajikistan", "Vanuatu"]
  let options = zip(["SR", "NL", "KW", "BW", "TJ", "VU"], names).map { code, name in
    Country(code: code, code3: nil, nameEN: name, nameFR: name, emoji: nil)
  }
  return GameView(
    question: GameQuestion(answer: answer, options: options),
    gameMode: .guessCountry,
    lastResult: nil,
    timerSession: GameTimer().makeSession(duration: 32),
    score: 7,
    best: 13,
    language: .french,
    onAnswer: { _ in },
  )
  .padding()
}

#Preview("Guess flag idle") {
  let answer = Country(code: "VU", code3: "VUT", nameEN: "Vanuatu", nameFR: "Vanuatu", emoji: "🇻🇺")
  let names = ["Suriname", "Netherlands", "Kuwait", "Botswana", "Tajikistan", "Vanuatu"]
  let options = zip(["SR", "NL", "KW", "BW", "TJ", "VU"], names).map { code, name in
    Country(code: code, code3: nil, nameEN: name, nameFR: name, emoji: nil)
  }
  return GameView(
    question: GameQuestion(answer: answer, options: options),
    gameMode: .guessFlag,
    lastResult: nil,
    timerSession: GameTimer().makeSession(duration: 32),
    score: 7,
    best: 13,
    language: .french,
    onAnswer: { _ in },
  )
  .padding()
}

#Preview("Guess flag wrong") {
  let answer = Country(code: "VU", code3: "VUT", nameEN: "Vanuatu", nameFR: "Vanuatu", emoji: "🇻🇺")
  let names = ["Suriname", "Netherlands", "Kuwait", "Botswana", "Tajikistan", "Vanuatu"]
  let options = zip(["SR", "NL", "KW", "BW", "TJ", "VU"], names).map { code, name in
    Country(code: code, code3: nil, nameEN: name, nameFR: name, emoji: nil)
  }
  let picked = options[0]
  return GameView(
    question: GameQuestion(answer: answer, options: options),
    gameMode: .guessFlag,
    lastResult: .wrong(picked: picked, correct: answer),
    timerSession: GameTimer().makeSession(duration: 8),
    score: 7,
    best: 13,
    language: .french,
    onAnswer: { _ in },
  )
  .padding()
}
