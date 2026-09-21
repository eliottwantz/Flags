//  GameMode.swift
//  Flags
//
//  Created by Eliott Wantz on 21/09/2026.
//  SPDX-License-Identifier: MIT

import Foundation
import SQLiteData

/// Playable game modes.
///
/// - `guessCountry`: see a flag, pick the country name (original mode).
/// - `guessFlag`: see a country name, pick the flag (reverse mode).
enum GameMode: String, Sendable, Codable, CaseIterable, Identifiable, QueryBindable {
  case guessCountry
  case guessFlag

  var id: String { rawValue }

  var title: String {
    switch self {
    case .guessCountry: "Guess the Country"
    case .guessFlag: "Guess the Flag"
    }
  }

  var shortTitle: String {
    switch self {
    case .guessCountry: "Country"
    case .guessFlag: "Flag"
    }
  }

  var description: String {
    switch self {
    case .guessCountry: "See a flag, pick the right country name."
    case .guessFlag: "See a country name, tap the right flag."
    }
  }

  var rules: String {
    switch self {
    case .guessCountry: "Guess as many flags as you can in 1 minute. 6 names per flag."
    case .guessFlag: "Guess as many countries as you can in 1 minute. 6 flags per name."
    }
  }

  var systemImage: String {
    switch self {
    case .guessCountry: "textformat"
    case .guessFlag: "flag.fill"
    }
  }
}
