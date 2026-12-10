package com.strela.onebox.xray.desktop

import com.sun.jna.Library
import com.sun.jna.Memory
import com.sun.jna.Native
import com.sun.jna.Pointer
import com.sun.jna.StringArray
import com.sun.jna.ptr.IntByReference
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Мини-аналог [Process]: нужен, чтобы Linux-запуск мог передать tun-fd. */
internal interface XrayProcess {
    val pid: Long

    fun waitFor(): Int

    fun waitFor(timeout: Long, unit: TimeUnit): Boolean

    fun destroy()

    fun destroyForcibly()
}

/** Обычный дочерний процесс JVM (Windows и Proxy-режим на любой платформе). */
internal class JvmProcess(private val process: Process) : XrayProcess {

    override val pid: Long get() = process.pid()

    override fun waitFor(): Int = process.waitFor()

    override fun waitFor(timeout: Long, unit: TimeUnit): Boolean =
        process.waitFor(timeout, unit)

    override fun destroy() {
        process.destroy()
    }

    override fun destroyForcibly() {
        process.destroyForcibly()
    }
}

/**
 * Запуск процесса с передачей файлового дескриптора.
 *
 * Java `ProcessBuilder` закрывает в ребёнке все fd, кроме 0–2, поэтому
 * унаследовать tun из JVM нельзя. На Linux используем `posix_spawn` напрямую
 * через JNA: dup2(tunFd, 3) и `xray.tun.fd=3` в окружении. Windows дескрипторы
 * не нужны — там ядро открывает Wintun по имени адаптера.
 */
internal object PosixSpawn {

    private const val SIGTERM = 15
    private const val SIGKILL = 9
    private const val EINTR = 4
    private const val O_WRONLY = 1

    /** Сколько байт выделить под непрозрачный `posix_spawn_file_actions_t`. */
    private const val FILE_ACTIONS_SIZE = 1024L

    private interface LibC : Library {
        fun posix_spawnp(
            pid: IntByReference,
            file: String,
            fileActions: Pointer?,
            attrp: Pointer?,
            argv: Pointer,
            envp: Pointer,
        ): Int

        fun posix_spawn_file_actions_init(actions: Pointer): Int

        fun posix_spawn_file_actions_destroy(actions: Pointer): Int

        fun posix_spawn_file_actions_adddup2(actions: Pointer, fd: Int, newfd: Int): Int

        fun posix_spawn_file_actions_addopen(
            actions: Pointer,
            fd: Int,
            path: String,
            oflag: Int,
            mode: Int,
        ): Int

        fun waitpid(pid: Int, status: IntByReference, options: Int): Int

        fun kill(pid: Int, sig: Int): Int
    }

    private val libc: LibC by lazy { Native.load("c", LibC::class.java) }

    /**
     * Запускает [binary] с аргументами [args], подменяя fd 3 на [tunFd].
     * stdout/stderr уходят в /dev/null: журнал ядра нам не нужен.
     */
    fun spawnWithFd(binary: String, args: List<String>, tunFd: Int): XrayProcess {
        val actions = Memory(FILE_ACTIONS_SIZE)
        checkCall(libc.posix_spawn_file_actions_init(actions), "posix_spawn_file_actions_init")
        val pidRef = IntByReference(0)
        try {
            checkCall(
                libc.posix_spawn_file_actions_adddup2(actions, tunFd, TUN_FD),
                "posix_spawn_file_actions_adddup2($tunFd, $TUN_FD)",
            )
            checkCall(
                libc.posix_spawn_file_actions_addopen(actions, 1, "/dev/null", O_WRONLY, 0),
                "posix_spawn_file_actions_addopen(stdout)",
            )
            checkCall(
                libc.posix_spawn_file_actions_addopen(actions, 2, "/dev/null", O_WRONLY, 0),
                "posix_spawn_file_actions_addopen(stderr)",
            )

            val argv = StringArray(arrayOf(binary) + args)
            val env = System.getenv().toMutableMap().apply {
                this["xray.tun.fd"] = TUN_FD.toString()
            }
            val envp = StringArray(env.map { (key, value) -> "$key=$value" }.toTypedArray())

            val rc = libc.posix_spawnp(pidRef, binary, actions, null, argv, envp)
            if (rc != 0) {
                throw IllegalStateException("posix_spawnp($binary) не удался: errno=$rc")
            }
        } catch (e: Throwable) {
            libc.posix_spawn_file_actions_destroy(actions)
            throw e
        }
        libc.posix_spawn_file_actions_destroy(actions)
        return SpawnedProcess(pidRef.value)
    }

    private fun checkCall(rc: Int, operation: String) {
        if (rc != 0) throw IllegalStateException("$operation не удался: errno=$rc")
    }

    /** fd, который получает дочерний процесс; совпадает с xray.tun.fd. */
    private const val TUN_FD = 3

    private class SpawnedProcess(processId: Int) : XrayProcess {

        private val done = CountDownLatch(1)

        @Volatile
        private var exitCode: Int = -1

        override val pid: Long = processId.toLong()

        init {
            Thread {
                exitCode = waitForPid(processId)
                done.countDown()
            }.apply {
                name = "xray-reaper-$processId"
                isDaemon = true
                start()
            }
        }

        override fun waitFor(): Int {
            done.await()
            return exitCode
        }

        override fun waitFor(timeout: Long, unit: TimeUnit): Boolean =
            done.await(timeout, unit)

        override fun destroy() {
            libc.kill(pid.toInt(), SIGTERM)
        }

        override fun destroyForcibly() {
            libc.kill(pid.toInt(), SIGKILL)
        }

        private fun waitForPid(target: Int): Int {
            val status = IntByReference(0)
            while (true) {
                val rc = libc.waitpid(target, status, 0)
                if (rc == target) break
                if (rc < 0 && Native.getLastError() == EINTR) continue
                return -1
            }
            val raw = status.value
            return if (raw and 0x7f == 0) {
                (raw shr 8) and 0xff
            } else {
                128 + (raw and 0x7f)
            }
        }
    }
}
