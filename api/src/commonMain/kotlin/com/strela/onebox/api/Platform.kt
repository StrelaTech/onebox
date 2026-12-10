package com.strela.onebox.api

/**
 * Контекст платформы, который прослойка передаёт ядрам и мосту.
 *
 * На Android это `android.content.Context` (actual — typealias), поэтому
 * существующий код передаёт Activity/Application без изменений. На JVM
 * (десктоп) это пустой маркер: Linux/Windows-мосты не нуждаются в контексте
 * Android, а всё состояние берут из окружения процесса.
 */
expect abstract class PlatformContext

/** Сообщение уровня info в платформенный журнал. */
expect fun platformLogInfo(message: String)

/** Сообщение уровня warning в платформенный журнал. */
expect fun platformLogWarning(message: String, throwable: Throwable? = null)

/** Сообщение уровня error в платформенный журнал. */
expect fun platformLogError(message: String, throwable: Throwable? = null)

/** Текущее время в миллисекундах эпохи (общий аналог System.currentTimeMillis). */
expect fun currentTimeMillis(): Long

/** Принято байт процессом с момента запуска; 0 — платформа не умеет считать. */
expect fun processReceivedBytes(): Long

/** Отправлено байт процессом с момента запуска; 0 — платформа не умеет считать. */
expect fun processSentBytes(): Long
