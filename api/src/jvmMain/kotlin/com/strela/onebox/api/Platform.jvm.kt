package com.strela.onebox.api

/** На десктопе отдельного платформенного контекста нет. */
actual abstract class PlatformContext

/**
 * Готовый маркер для десктопного приложения: `VpnConnector.start(DesktopPlatformContext)`.
 * На Android этот класс не существует — там используется `Context` напрямую.
 */
object DesktopPlatformContext : PlatformContext()

actual fun platformLogInfo(message: String) {
    println("[info] $message")
}

actual fun platformLogWarning(message: String, throwable: Throwable?) {
    System.err.println("[warn] $message")
    throwable?.printStackTrace()
}

actual fun platformLogError(message: String, throwable: Throwable?) {
    System.err.println("[error] $message")
    throwable?.printStackTrace()
}

actual fun currentTimeMillis(): Long = System.currentTimeMillis()

// Универсального счётчика сетевого трафика процесса в JVM нет — ядро/мост
// десктопа может отдать свою статистику позже.
actual fun processReceivedBytes(): Long = 0L

actual fun processSentBytes(): Long = 0L
