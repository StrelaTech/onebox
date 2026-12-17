package com.strela.onebox

import android.content.Context
import android.os.Handler
import android.os.Looper
import org.json.JSONObject
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Owns the single Go core child process for this application UID. Shared by
 * MainActivity (UI launch) and OneBoxVpnService (boot autostart) so only one
 * daemon instance is ever started.
 */
object CoreProcess {
    private val mainHandler = Handler(Looper.getMainLooper())

    private var process: Process? = null
    private var handshake: Map<String, Any>? = null
    private var starting = false
    private val waiters = mutableListOf<(Map<String, Any>?, String?, String?) -> Unit>()

    @Volatile
    var tunSocketPath: String = ""

    fun start(
        context: Context,
        dataDir: String,
        tunSocket: String,
        autoStart: Boolean,
        callback: (Map<String, Any>?, String?, String?) -> Unit,
    ) {
        tunSocketPath = tunSocket
        var immediate: Map<String, Any>? = null
        var startThread = false
        synchronized(this) {
            val existing = process
            if (existing != null && existing.isAlive && handshake != null) {
                immediate = handshake
            } else {
                waiters.add(callback)
                if (!starting) {
                    starting = true
                    startThread = true
                }
            }
        }
        if (immediate != null) {
            mainHandler.post { callback(immediate, null, null) }
            return
        }
        if (startThread) {
            val appContext = context.applicationContext
            Thread {
                launch(appContext, dataDir, tunSocket, autoStart)
            }.start()
        }
    }

    private fun finish(map: Map<String, Any>?, errorCode: String?, errorMessage: String?) {
        val toNotify: List<(Map<String, Any>?, String?, String?) -> Unit>
        synchronized(this) {
            starting = false
            toNotify = waiters.toList()
            waiters.clear()
        }
        mainHandler.post {
            for (cb in toNotify) {
                cb(map, errorCode, errorMessage)
            }
        }
    }

    private fun launch(context: Context, dataDir: String, tunSocket: String, autoStart: Boolean) {
        val exe = File(context.applicationInfo.nativeLibraryDir, "libonebox_core.so")
        if (!exe.exists()) {
            finish(null, "CORE_MISSING", "native core binary not found: ${exe.absolutePath}")
            return
        }
        val args = mutableListOf(
            exe.absolutePath,
            "--data-dir=$dataDir",
            "--tun-socket=$tunSocket",
        )
        if (autoStart) args.add("--autostart")

        val proc = try {
            ProcessBuilder(args)
                .directory(context.filesDir)
                .start()
        } catch (e: Exception) {
            finish(null, "CORE_START", e.message)
            return
        }

        synchronized(this) {
            process = proc
            handshake = null
        }

        val replied = AtomicBoolean(false)
        fun succeed(map: Map<String, Any>) {
            if (replied.compareAndSet(false, true)) {
                synchronized(this) { handshake = map }
                finish(map, null, null)
            }
        }
        fun fail(code: String, message: String?) {
            if (replied.compareAndSet(false, true)) {
                finish(null, code, message)
            }
        }

        // Drain stderr so the child never blocks on a full pipe.
        Thread {
            try {
                proc.errorStream.bufferedReader().useLines { lines ->
                    lines.forEach { android.util.Log.i("OneBoxCore", it) }
                }
            } catch (_: Exception) {
            }
        }.start()

        // Handshake line arrives on stdout as JSON: {"port":...,"token":...}
        Thread {
            try {
                val reader = BufferedReader(InputStreamReader(proc.inputStream))
                var line = reader.readLine()
                while (line != null) {
                    val trimmed = line.trim()
                    if (!replied.get() && trimmed.startsWith("{") && handshake == null) {
                        try {
                            val obj = JSONObject(trimmed)
                            if (obj.has("port") && obj.has("token")) {
                                val map = hashMapOf<String, Any>(
                                    "port" to obj.getInt("port"),
                                    "token" to obj.getString("token"),
                                    "version" to obj.optString("version"),
                                )
                                succeed(map)
                            }
                        } catch (_: Exception) {
                        }
                    }
                    line = reader.readLine()
                }
                if (process === proc) {
                    synchronized(this) {
                        process = null
                        handshake = null
                    }
                }
                if (!replied.get()) {
                    fail("CORE_EXIT", "onebox-core exited before handshake")
                }
            } catch (e: Exception) {
                if (!replied.get()) fail("CORE_START", e.message)
            }
        }.start()

        mainHandler.postDelayed({
            if (replied.compareAndSet(false, true)) {
                finish(null, "CORE_TIMEOUT", "onebox-core handshake timeout")
            }
        }, 15_000)
    }

    fun stop() {
        val proc: Process?
        synchronized(this) {
            proc = process
            process = null
            handshake = null
        }
        if (proc != null) {
            try {
                proc.destroy()
                if (proc.isAlive) proc.destroyForcibly()
            } catch (_: Exception) {
            }
        }
    }
}
