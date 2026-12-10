package com.strela.onebox.api

import android.net.TrafficStats
import android.os.Process
import com.strela.onebox.log.AppLog

actual typealias PlatformContext = android.content.Context

actual fun platformLogInfo(message: String) = AppLog.i(message)

actual fun platformLogWarning(message: String, throwable: Throwable?) {
    if (throwable == null) AppLog.w(message) else AppLog.w(message, throwable)
}

actual fun platformLogError(message: String, throwable: Throwable?) {
    if (throwable == null) AppLog.e(message) else AppLog.e(message, throwable)
}

actual fun currentTimeMillis(): Long = System.currentTimeMillis()

actual fun processReceivedBytes(): Long =
    TrafficStats.getUidRxBytes(Process.myUid()).takeIf { it >= 0 } ?: 0L

actual fun processSentBytes(): Long =
    TrafficStats.getUidTxBytes(Process.myUid()).takeIf { it >= 0 } ?: 0L
