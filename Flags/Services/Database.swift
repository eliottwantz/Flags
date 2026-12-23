//  Database.swift
//  Flags
//
//  Created by Eliott Wantz on 20/09/2026.
//  SPDX-License-Identifier: MIT

import Foundation
import SQLiteData

extension DependencyValues {
  mutating func bootstrapDatabase() throws {
    let database = try SQLiteData.defaultDatabase()
    var migrator = DatabaseMigrator()
    #if DEBUG
      migrator.eraseDatabaseOnSchemaChange = true
    #endif
    migrator.registerMigration("Create gameResults") { db in
      try #sql(
        """
        CREATE TABLE "gameResults" (
          "id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (uuid()),
          "playedAt" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT CURRENT_TIMESTAMP,
          "score" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
          "rounds" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
          "durationSeconds" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 60
        ) STRICT
        """
      )
      .execute(db)
      try #sql(
        """
        CREATE INDEX "index_gameResults_on_playedAt" ON "gameResults"("playedAt")
        """
      )
      .execute(db)
    }
    migrator.registerMigration("Add score index to gameResults") { db in
      try #sql(
        """
        CREATE INDEX "index_gameResults_on_score" ON "gameResults"("score")
        """
      )
      .execute(db)
    }
    migrator.registerMigration("Add gameMode to gameResults") { db in
      try #sql(
        """
        ALTER TABLE "gameResults" ADD COLUMN "gameMode" TEXT NOT NULL DEFAULT 'guessCountry'
        """
      )
      .execute(db)
      try #sql(
        """
        CREATE INDEX "index_gameResults_on_gameMode" ON "gameResults"("gameMode")
        """
      )
      .execute(db)
      try #sql(
        """
        CREATE INDEX "index_gameResults_on_gameMode_score" ON "gameResults"("gameMode", "score")
        """
      )
      .execute(db)
    }
    migrator.registerMigration("Create gameRounds") { db in
      try #sql(
        """
        CREATE TABLE "gameRounds" (
          "id" TEXT PRIMARY KEY NOT NULL ON CONFLICT REPLACE DEFAULT (uuid()),
          "gameResultID" TEXT NOT NULL REFERENCES "gameResults"("id") ON DELETE CASCADE,
          "position" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0,
          "answerCode" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
          "pickedCode" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT ''
        ) STRICT
        """
      )
      .execute(db)
      try #sql(
        """
        CREATE INDEX "index_gameRounds_on_gameResultID" ON "gameRounds"("gameResultID")
        """
      )
      .execute(db)
    }
    try migrator.migrate(database)
    defaultDatabase = database
    defaultSyncEngine = try SyncEngine(for: database, tables: GameResult.self, GameRound.self)
  }
}
