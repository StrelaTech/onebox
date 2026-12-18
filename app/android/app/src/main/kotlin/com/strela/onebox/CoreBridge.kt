package com.strela.onebox

import android.content.Context
import java.io.File

/**
 * JNI bridge to the Go core C-shared library. Used by OneBoxVpnService for
 * boot autostart; the Flutter UI talks to the same library directly via FFI.
 */
object CoreBridge {
    init {
        System.loadLibrary("onebox_core")
    }

    private external fun nativeStart(dataDir: String, tunSocket: String, xrayBin: String): Int
    private external fun nativeStop()
    private external fun nativeAutostart()
    private external fun nativeLastError(): String?

    @Synchronized
    fun start(context: Context, dataDir: String, tunSocket: String, autoStart: Boolean): String? {
        val xray = File(context.applicationInfo.nativeLibraryDir, "libonebox_xray.so").absolutePath
        val rc = try {
            nativeStart(dataDir, tunSocket, xray)
        } catch (e: Throwable) {
            return e.message ?: "native core load failed"
        }
        if (rc != 0) {
            return nativeLastError() ?: "core start failed"
        }
        if (autoStart) {
            nativeAutostart()
        }
        return null
    }

    @Synchronized
    fun stop() {
        try {
            nativeStop()
        } catch (_: Throwable) {
        }
    }
}
