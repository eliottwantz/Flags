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

  var body: some View {
    VStack(spacing: 16) {
      HUDView(timerSession: timerSession, score: score, best: best)
        .padding([.top, .horizontal])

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

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 10)], spacing: 10) {
          ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
            AnswerButton(
              title: country.displayName(for: language),
              state: state(for: country),
              action: { onAnswer(country) }
            )
            .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
            .accessibilityLabel("\(country.displayName(for: language))")
          }
        }
        .padding()
      case .guessFlag:
        CountryPromptCard(
          name: question.answer.displayName(for: language),
          feedback: lastResult
        )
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

        LazyVGrid(
          columns: [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
          ],
          spacing: 10
        ) {
          ForEach(Array(question.options.enumerated()), id: \.element.id) { index, country in
            FlagAnswerButton(
              assetName: country.assetName,
              accessibilityName: country.displayName(for: language),
              state: state(for: country),
              action: { onAnswer(country) }
            )
            .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")))
            .aspectRatio(4 / 3, contentMode: .fit)
          }
        }
        .padding()
      }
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

/// Prompt card for Guess-the-Flag: big country name to match to a flag.
struct CountryPromptCard: View {
  let name: String
  let feedback: AnswerResult?

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var isCorrect: Bool {
    if case .correct = feedback { true } else { false }
  }

  private var isWrong: Bool {
    if case .wrong = feedback { true } else { false }
  }

  var body: some View {
    VStack(spacing: 8) {
      Text("Which flag is")
        .font(.subheadline)
        .foregroundStyle(.secondary)
      Text(name)
        .font(.largeTitle.bold())
        .multilineTextAlignment(.center)
        .lineLimit(3)
        .minimumScaleFactor(0.7)
      if isCorrect {
        Label("Correct! +1", systemImage: "checkmark")
          .font(.headline.bold())
          .foregroundStyle(.green.contrastingText())
          .padding(.horizontal, 14)
          .padding(.vertical, 8)
          .background(.green, in: .capsule)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(20)
    .background(isCorrect ? .green : isWrong ? .red : cardBackground, in: RoundedRectangle(cornerRadius: 20))
    .overlay {
      RoundedRectangle(cornerRadius: 20)
        .strokeBorder(.secondary.opacity(0.3), lineWidth: 1)
    }
    .shadow(
      color: isCorrect ? .green.opacity(0.25) : isWrong ? .red.opacity(0.25) : .black.opacity(0.15),
      radius: isCorrect ? 30 : isWrong ? 24 : 12,
      y: 8
    )
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Country to guess: \(name)")
  }

  private var cardBackground: Color {
    #if os(iOS)
      Color(.secondarySystemBackground)
    #else
      Color(nsColor: .controlBackgroundColor)
    #endif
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
    onAnswer: { _ in }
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
    onAnswer: { _ in }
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
    onAnswer: { _ in }
  )
  .padding()
}
