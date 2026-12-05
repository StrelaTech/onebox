package com.strela.onebox.log

import android.content.Context
import android.util.Log
import java.io.File
import java.io.RandomAccessFile
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Логгер приложения: пишет сообщения в файл `filesDir/logs.log` (в дополнение к logcat).
 * Файл — обычный текстовый, доступен через `run-as com.strela.onebox` или через share.
 *
 * Пишем синхронно под блокировкой: объёмы небольшие, а так гарантирован порядок строк
 * и отсутствие гонок между потоками (UI, сервис, поток ядра).
 */
object AppLog {

    private const val TAG = "OneBox"
    private const val FILE_NAME = "logs.log"
    private const val MAX_BYTES = 2L * 1024 * 1024 // 2 МБ — затем ротация

    /** Как часто проверять старые записи при активном логировании. */
    private const val PURGE_INTERVAL_MS = 60L * 60 * 1000
    private const val DAY_MS = 24L * 60 * 60 * 1000

    private val lock = Any()
    private val timeFormat = SimpleDateFormat("yyyy-MM-dd HH:mm:ss.SSS", Locale.US)

    /** Шаблон строки журнала: «дата время I/Тег: сообщение». */
    private val entryRegex =
        Regex("""^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3}) ([EIWD])/[A-Za-z0-9_]+:(?: (.*))?$""")

    @Volatile
    private var logFile: File? = null

    /** Срок хранения записей в днях; 0 — бессрочно. */
    @Volatile
    private var retentionDays = 0

    @Volatile
    private var lastPurgeAt = 0L

    /** Включает запись в файл. Идемпотентно — можно звать из Activity и из сервиса. */
    fun init(context: Context) {
        synchronized(lock) {
            if (logFile != null) return
            logFile = File(context.applicationContext.filesDir, FILE_NAME)
            append("── сессия начата ──")
        }
    }

    val file: File?
        get() = logFile

    /**
     * Задаёт срок хранения записей (дни; 0 — бессрочно) и сразу удаляет
     * устаревшие строки из текущего и резервного файла.
     */
    fun setRetentionDays(days: Int) {
        retentionDays = days.coerceAtLeast(0)
        lastPurgeAt = 0L
        purgeOldEntries(force = true)
    }

    fun d(message: String) = log(Log.DEBUG, message, null)

    fun i(message: String) = log(Log.INFO, message, null)

    fun w(message: String, throwable: Throwable? = null) = log(Log.WARN, message, throwable)

    fun e(message: String, throwable: Throwable? = null) = log(Log.ERROR, message, throwable)

    /** Очищает файл журнала, оставляя отметку о сбросе. */
    fun clear() {
        val target = logFile ?: return
        synchronized(lock) {
            try {
                target.writeText("")
            } catch (_: Exception) {
                // если файл занят — просто не чистим, логирование продолжит работать
            }
        }
        append("── журнал очищен пользователем ──")
    }

    /**
     * Хвост журнала для консоли (последние [limitBytes]), с разрыва первой
     * обрубленной строки. Весь файл, если он меньше лимита; "" — файла нет.
     */
    fun tail(limitBytes: Long = 256L * 1024): String {
        val target = logFile ?: return ""
        synchronized(lock) {
            return try {
                val length = target.length()
                if (length <= limitBytes) {
                    target.readText()
                } else {
                    RandomAccessFile(target, "r").use { raf ->
                        raf.seek(length - limitBytes)
                        val bytes = ByteArray(limitBytes.toInt())
                        raf.readFully(bytes)
                        String(bytes, Charsets.UTF_8).substringAfter('\n', "")
                    }
                }
            } catch (_: Exception) {
                ""
            }
        }
    }

    /**
     * Хвост журнала, разобранный на записи (для подсветки в консоли).
     * Строки стектрейса (без префикса уровня) приклеиваются к предыдущей записи,
     * служебные маркеры («── сессия начата ──») идут отдельными записями
     * с severity = null.
     */
    fun tailEntries(limitBytes: Long = 256L * 1024): List<LogEntry> {
        val raw = tail(limitBytes)
        if (raw.isBlank()) return emptyList()
        val entries = ArrayList<LogEntry>()
        for (line in raw.lines()) {
            val match = entryRegex.matchEntire(line)
            if (match != null) {
                entries += LogEntry(severity = match.groupValues[2].single(), text = line)
            } else if (line.isNotBlank()) {
                val last = entries.lastOrNull()
                if (last != null && last.severity != null) {
                    // продолжение предыдущей записи — многострочный стектрейс
                    entries[entries.lastIndex] = last.copy(text = last.text + "\n" + line)
                } else {
                    entries += LogEntry(severity = null, text = line)
                }
            }
        }
        return entries
    }

    private fun log(level: Int, message: String, throwable: Throwable?) {
        // logcat — как обычно (фильтруются по тегу OneBox)
        when (level) {
            Log.ERROR -> Log.e(TAG, message, throwable)
            Log.WARN -> Log.w(TAG, message, throwable)
            Log.INFO -> Log.i(TAG, message, throwable)
            else -> Log.d(TAG, message, throwable)
        }

        val severity = when (level) {
            Log.ERROR -> "E"
            Log.WARN -> "W"
            Log.INFO -> "I"
            else -> "D"
        }
        val line = buildString {
            append(timeFormat.format(Date()))
            append(' ').append(severity).append('/').append(TAG).append(": ").append(message)
            if (throwable != null) {
                append('\n').append(throwable.stackTraceToString())
            }
        }
        append(line)
    }

    private fun append(line: String) {
        val target = logFile ?: return
        purgeOldEntries()
        synchronized(lock) {
            try {
                rotateIfNeeded(target)
                target.appendText(line + "\n")
            } catch (_: Exception) {
                // не логируем ошибку логирования самим логированием
            }
        }
    }

    /** Удаляет строки старше срока хранения; не чаще раза в час (или [force]). */
    private fun purgeOldEntries(force: Boolean = false) {
        val days = retentionDays
        if (days <= 0) return
        val target = logFile ?: return
        val now = System.currentTimeMillis()
        if (!force && now - lastPurgeAt < PURGE_INTERVAL_MS) return
        lastPurgeAt = now
        val cutoff = now - days * DAY_MS
        synchronized(lock) {
            purgeFile(target, cutoff)
            val backup = File(target.parentFile, "$FILE_NAME.1")
            if (backup.exists()) purgeFile(backup, cutoff)
        }
    }

    /**
     * Перезаписывает [file], оставляя только записи новее [cutoff].
     * Многострочные продолжения (стектрейсы) следуют за своей записью.
     */
    private fun purgeFile(file: File, cutoff: Long) {
        if (!file.exists() || file.length() == 0L) return
        val kept = ArrayList<String>()
        var keepContinuation = false
        var removed = false
        try {
            file.bufferedReader().useLines { lines ->
                lines.forEach { line ->
                    val match = entryRegex.matchEntire(line)
                    if (match != null) {
                        val timestamp = runCatching {
                            timeFormat.parse(match.groupValues[1])?.time ?: 0L
                        }.getOrDefault(0L)
                        if (timestamp == 0L || timestamp >= cutoff) {
                            kept += line
                            keepContinuation = true
                        } else {
                            removed = true
                            keepContinuation = false
                        }
                    } else if (keepContinuation) {
                        kept += line
                    } else {
                        removed = true
                    }
                }
            }
            if (removed) {
                file.writeText(if (kept.isEmpty()) "" else kept.joinToString("\n") + "\n")
            }
        } catch (_: Exception) {
            // не мешаем логированию, если файл занят или недоступен
        }
    }

    private fun rotateIfNeeded(target: File) {
        if (target.length() <= MAX_BYTES) return
        val backup = File(target.parentFile, "$FILE_NAME.1")
        if (backup.exists()) backup.delete()
        target.renameTo(backup)
    }
}

/** Одна строка журнала в консоли: уровень (null — служебная строка) и исходный текст. */
data class LogEntry(
    val severity: Char?,
    val text: String,
)
