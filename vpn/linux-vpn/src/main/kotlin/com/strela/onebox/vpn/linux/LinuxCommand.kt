package com.strela.onebox.vpn.linux

import java.util.concurrent.TimeUnit

/**
 * Запуск системных утилит Linux (`ip`, `nft`, `resolvectl`) без shell.
 * Аргументы передаются массивом — пробелы и кавычки в значениях безопасны.
 */
internal object LinuxCommand {

    data class Result(val exitCode: Int, val output: String) {
        val ok: Boolean get() = exitCode == 0
    }

    /**
     * Выполняет команду и возвращает результат. [errorPrefix] попадает в лог
     * при ненулевом коде; [check] бросает исключение, если команда важна
     * для работы туннеля.
     */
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
            process.waitFor(15, TimeUnit.SECONDS)
            Result(process.exitValue(), output.trim())
        } catch (e: Exception) {
            LinuxLog.w("команда не запустилась: ${command.joinToString(" ")}", e)
            if (check) throw IllegalStateException("не удалось выполнить ${command.first()}", e)
            return false
        }

        if (!result.ok) {
            val message = "$errorPrefix${command.joinToString(" ")} → код ${result.exitCode}: ${result.output}"
            if (check) throw IllegalStateException(message)
            LinuxLog.w(message)
        }
        return result.ok
    }

    /** Выполняет несколько команд одной оболочкой PowerShell/nft-скриптом. */
    fun stdin(vararg command: String, script: String, check: Boolean = false): Boolean {
        val result = try {
            val process = ProcessBuilder(*command)
                .redirectErrorStream(true)
                .start()
            process.outputStream.bufferedWriter().use { it.write(script) }
            val output = process.inputStream.bufferedReader().use { it.readText() }
            process.waitFor(15, TimeUnit.SECONDS)
            Result(process.exitValue(), output.trim())
        } catch (e: Exception) {
            LinuxLog.w("команда не запустилась: ${command.joinToString(" ")}", e)
            if (check) throw IllegalStateException("не удалось выполнить ${command.first()}", e)
            return false
        }
        if (!result.ok) {
            val message = "${command.joinToString(" ")} → код ${result.exitCode}: ${result.output}"
            if (check) throw IllegalStateException(message)
            LinuxLog.w(message)
        }
        return result.ok
    }

    /** Есть ли утилита в PATH. */
    fun exists(name: String): Boolean = run("which", name)
}

internal object LinuxLog {
    private const val PREFIX = "[linux-vpn]"

    fun i(message: String) = println("$PREFIX $message")

    fun w(message: String, throwable: Throwable? = null) {
        System.err.println("$PREFIX $message")
        throwable?.printStackTrace()
    }
}
