//  GameMode.swift
//  Flags
//
//  Created by Eliott Wantz on 21/09/2026.
//  SPDX-License-Identifier: MIT

import Foundation
import SQLiteData
import SwiftUI

enum GameMode: String, Sendable, Codable, CaseIterable, Identifiable, QueryBindable {
  case guessCountry
  case guessFlag

  var id: String { rawValue }

  // `LocalizedStringKey` (not `String`) so the String Catalog extracts these and
  // `Text` resolves them against the in-app `\.locale` override.

  var title: LocalizedStringKey {
    switch self {
    case .guessCountry: "Guess the Country"
    case .guessFlag: "Guess the Flag"
    }
  }

  var shortTitle: LocalizedStringKey {
    switch self {
    case .guessCountry: "Country"
    case .guessFlag: "Flag"
    }
  }

  var description: LocalizedStringKey {
    switch self {
    case .guessCountry: "See a flag, pick its name"
    case .guessFlag: "See a name, pick its flag"
    }
  }

  var systemImage: String {
    switch self {
    case .guessCountry: "textformat"
    case .guessFlag: "flag.fill"
    }
  }

  /// Keyboard shortcut digit used by the Game menu (⌘1, ⌘2).
  var shortcutDigit: Character {
    switch self {
    case .guessCountry: "1"
    case .guessFlag: "2"
    }
  }
}
