//  GameRound.swift
//  Flags
//
//  Created by Eliott Wantz on 23/12/2026.
//  SPDX-License-Identifier: MIT

import Foundation
import SQLiteData

/// One answered question of a finished game. Synced with its parent `GameResult`
/// (deleted with it via `ON DELETE CASCADE`).
@Table
struct GameRound: Identifiable, Hashable, Sendable {
  let id: UUID
  var gameResultID: GameResult.ID
  var position = 0
  /// ISO alpha-2 code of the right answer.
  var answerCode = ""
  /// ISO alpha-2 code the player picked.
  var pickedCode = ""
}

extension GameRound {
  var isCorrect: Bool { answerCode == pickedCode }
}

/// In-memory record of an answered question, kept by `GameViewModel` during a game.
struct RoundRecord: Sendable, Hashable, Identifiable {
  let position: Int
  let answer: Country
  let picked: Country

  var id: Int { position }
  var isCorrect: Bool { answer == picked }
}
