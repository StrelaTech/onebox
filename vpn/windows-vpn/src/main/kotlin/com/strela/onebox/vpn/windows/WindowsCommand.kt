package com.strela.onebox.vpn.windows

import java.util.concurrent.TimeUnit

/** Запуск Windows-утилит (netsh, powershell) без shell-инъекций. */
internal object WindowsCommand {

    fun run(
        vararg command: String,
        check: Boolean = false,
        errorPrefix: String = "",
    ): Boolean {
        val result = try {
            val process = ProcessBuilder(*command)
                .redirectErrorStream(true)
                .start()
            val output = process.inputStream.bufferedReader().use { it.readText() }
            process.waitFor(30, TimeUnit.SECONDS)
            process.exitValue() to output.trim()
        } catch (e: Exception) {
            WindowsLog.w("команда не запустилась: ${command.joinToString(" ")}", e)
            if (check) throw IllegalStateException("не удалось выполнить ${command.first()}", e)
            return false
        }
        val (code, output) = result
        if (code != 0) {
            val message = "$errorPrefix${command.joinToString(" ")} → код $code: $output"
            if (check) throw IllegalStateException(message)
            WindowsLog.w(message)
        }
        return code == 0
    }

    /** Выполняет PowerShell-скрипт одной строкой. */
    fun powershell(
        script: String,
        check: Boolean = false,
        errorPrefix: String = "",
    ): Boolean = run(
        "powershell", "-NoProfile", "-NonInteractive", "-Command", script,
        check = check,
        errorPrefix = errorPrefix,
    )

    /** Возвращает stdout PowerShell-скрипта (или null при ошибке). */
    fun powershellOutput(script: String): String? = try {
        val process = ProcessBuilder(
            "powershell", "-NoProfile", "-NonInteractive", "-Command", script
        ).redirectErrorStream(true).start()
        val output = process.inputStream.bufferedReader().use { it.readText() }.trim()
        process.waitFor(30, TimeUnit.SECONDS)
        if (process.exitValue() == 0) output else null
    } catch (e: Exception) {
        WindowsLog.w("powershell не запустился", e)
        null
    }
}

internal object WindowsLog {
    private const val PREFIX = "[windows-vpn]"

    fun i(message: String) = println("$PREFIX $message")

    fun w(message: String, throwable: Throwable? = null) {
        System.err.println("$PREFIX $message")
        throwable?.printStackTrace()
    }
}
