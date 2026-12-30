package com.speakbridge.app.speakbridge

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

class SpeakBridgeDatabase(context: Context) :
    SQLiteOpenHelper(context, DB_NAME, null, DB_VERSION) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS kv_settings (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS completed_lessons (
                lesson_id TEXT PRIMARY KEY,
                completed_at INTEGER NOT NULL,
                best_score REAL NOT NULL,
                attempts INTEGER NOT NULL DEFAULT 1
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS favorite_words (
                word_id TEXT PRIMARY KEY,
                added_at INTEGER NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS practice_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                mode_id TEXT NOT NULL,
                scenario_id TEXT NOT NULL,
                level TEXT NOT NULL,
                user_text TEXT NOT NULL,
                expected_text TEXT NOT NULL,
                natural_suggestion TEXT NOT NULL,
                tamil_feedback TEXT NOT NULL,
                match_ratio REAL NOT NULL,
                used_voice INTEGER NOT NULL DEFAULT 0,
                created_at INTEGER NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE INDEX IF NOT EXISTS idx_practice_created
            ON practice_history(created_at DESC)
            """.trimIndent()
        )
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS conversation_turns (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                session_id TEXT NOT NULL,
                speaker TEXT NOT NULL,
                text TEXT NOT NULL,
                tamil_hint TEXT,
                created_at INTEGER NOT NULL
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        onCreate(db)
    }

    fun setSetting(key: String, value: String) {
        val db = writableDatabase
        val values = ContentValues().apply {
            put("key", key)
            put("value", value)
        }
        db.insertWithOnConflict("kv_settings", null, values, SQLiteDatabase.CONFLICT_REPLACE)
    }

    fun getAllSettings(): Map<String, String> {
        val result = mutableMapOf<String, String>()
        val db = readableDatabase
        db.rawQuery("SELECT key, value FROM kv_settings", null).use { cursor ->
            while (cursor.moveToNext()) {
                result[cursor.getString(0)] = cursor.getString(1)
            }
        }
        return result
    }

    fun markLessonCompleted(lessonId: String, score: Double) {
        val db = writableDatabase
        val now = System.currentTimeMillis()
        var existingBest = 0.0
        var existingAttempts = 0
        db.rawQuery(
            "SELECT best_score, attempts FROM completed_lessons WHERE lesson_id = ?",
            arrayOf(lessonId)
        ).use { c ->
            if (c.moveToFirst()) {
                existingBest = c.getDouble(0)
                existingAttempts = c.getInt(1)
            }
        }
        val values = ContentValues().apply {
            put("lesson_id", lessonId)
            put("completed_at", now)
            put("best_score", maxOf(existingBest, score))
            put("attempts", existingAttempts + 1)
        }
        db.insertWithOnConflict("completed_lessons", null, values, SQLiteDatabase.CONFLICT_REPLACE)
    }

    fun getCompletedLessons(): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        readableDatabase.rawQuery(
            "SELECT lesson_id, completed_at, best_score, attempts FROM completed_lessons ORDER BY completed_at DESC",
            null
        ).use { c ->
            while (c.moveToNext()) {
                list.add(
                    mapOf(
                        "lessonId" to c.getString(0),
                        "completedAt" to c.getLong(1),
                        "bestScore" to c.getDouble(2),
                        "attempts" to c.getInt(3),
                    )
                )
            }
        }
        return list
    }

    fun setFavoriteWord(wordId: String, isFavorite: Boolean) {
        val db = writableDatabase
        if (isFavorite) {
            val values = ContentValues().apply {
                put("word_id", wordId)
                put("added_at", System.currentTimeMillis())
            }
            db.insertWithOnConflict("favorite_words", null, values, SQLiteDatabase.CONFLICT_REPLACE)
        } else {
            db.delete("favorite_words", "word_id = ?", arrayOf(wordId))
        }
    }

    fun getFavoriteWordIds(): List<String> {
        val list = mutableListOf<String>()
        readableDatabase.rawQuery(
            "SELECT word_id FROM favorite_words ORDER BY added_at DESC",
            null
        ).use { c ->
            while (c.moveToNext()) {
                list.add(c.getString(0))
            }
        }
        return list
    }

    fun addPracticeHistory(entry: Map<String, Any?>): Long {
        val values = ContentValues().apply {
            put("mode_id", entry["modeId"] as? String ?: "")
            put("scenario_id", entry["scenarioId"] as? String ?: "")
            put("level", entry["level"] as? String ?: "beginner")
            put("user_text", entry["userText"] as? String ?: "")
            put("expected_text", entry["expectedText"] as? String ?: "")
            put("natural_suggestion", entry["naturalSuggestion"] as? String ?: "")
            put("tamil_feedback", entry["tamilFeedback"] as? String ?: "")
            put("match_ratio", (entry["matchRatio"] as? Number)?.toDouble() ?: 0.0)
            put("used_voice", if (entry["usedVoice"] == true) 1 else 0)
            put("created_at", (entry["createdAt"] as? Number)?.toLong() ?: System.currentTimeMillis())
        }
        return writableDatabase.insert("practice_history", null, values)
    }

    fun getPracticeHistory(limit: Int = 200): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        readableDatabase.rawQuery(
            """
            SELECT id, mode_id, scenario_id, level, user_text, expected_text,
                   natural_suggestion, tamil_feedback, match_ratio, used_voice, created_at
            FROM practice_history
            ORDER BY created_at DESC
            LIMIT ?
            """.trimIndent(),
            arrayOf(limit.toString())
        ).use { c ->
            while (c.moveToNext()) {
                list.add(
                    mapOf(
                        "id" to c.getLong(0),
                        "modeId" to c.getString(1),
                        "scenarioId" to c.getString(2),
                        "level" to c.getString(3),
                        "userText" to c.getString(4),
                        "expectedText" to c.getString(5),
                        "naturalSuggestion" to c.getString(6),
                        "tamilFeedback" to c.getString(7),
                        "matchRatio" to c.getDouble(8),
                        "usedVoice" to (c.getInt(9) == 1),
                        "createdAt" to c.getLong(10),
                    )
                )
            }
        }
        return list
    }

    fun deletePracticeHistory() {
        writableDatabase.delete("practice_history", null, null)
        writableDatabase.delete("conversation_turns", null, null)
    }

    fun deleteAllProgress() {
        val db = writableDatabase
        db.delete("completed_lessons", null, null)
        db.delete("favorite_words", null, null)
        db.delete("practice_history", null, null)
        db.delete("conversation_turns", null, null)
        db.delete("kv_settings", "key IN ('streakDays','lastActiveDate','dailyGoalMinutes','totalVoiceTurns')", null)
    }

    companion object {
        private const val DB_NAME = "speakbridge.db"
        private const val DB_VERSION = 1
    }
}
