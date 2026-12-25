package com.strela.onebox

import android.content.Intent
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.File

/**
 * Thin Android VpnService shell for the Go core.
 *
 * The service only creates the tun interface, detaches its fd and sends it to
 * the Go daemon over the Unix socket `tun.sock` (SCM_RIGHTS). All routing,
 * xray-core and Kill Switch packet draining live in Go.
 */
class OneBoxVpnService : VpnService() {

    @Volatile
    private var notificationTitle: String = "OneBox"
    @Volatile
    private var notificationText: String = "VPN active"

    override fun onCreate() {
        super.onCreate()
        instance = this
        createChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val mtu = intent.getIntExtra(EXTRA_MTU, 1500)
                val excluded = intent.getStringExtra(EXTRA_EXCLUDED_ROUTES).orEmpty()
                val directApps = intent.getStringArrayListExtra(EXTRA_DIRECT_APPS) ?: arrayListOf()
                val proxyApps = intent.getStringArrayListExtra(EXTRA_PROXY_APPS) ?: arrayListOf()
                val socketPath = intent.getStringExtra(EXTRA_TUN_SOCKET)
                    ?: File(filesDir, "tun.sock").absolutePath
                startForegroundCompat(buildNotification(notificationTitle, notificationText))
                startTunnel(mtu, excluded, socketPath, directApps, proxyApps)
            }
            ACTION_BOOT -> {
                val mtu = intent.getIntExtra(EXTRA_MTU, 1500)
                val excluded = intent.getStringExtra(EXTRA_EXCLUDED_ROUTES).orEmpty()
                val directApps = intent.getStringArrayListExtra(EXTRA_DIRECT_APPS) ?: arrayListOf()
                val proxyApps = intent.getStringArrayListExtra(EXTRA_PROXY_APPS) ?: arrayListOf()
                val socketPath = intent.getStringExtra(EXTRA_TUN_SOCKET)
                    ?: File(filesDir, "tun.sock").absolutePath
                startForegroundCompat(buildNotification(notificationTitle, notificationText))
                val dataDir = File(filesDir, "data").absolutePath
                Thread {
                    val err = CoreBridge.start(applicationContext, dataDir, socketPath, autoStart = true)
                    if (err != null) {
                        Log.e(TAG, "boot core start failed: $err")
                        stopSelf()
                    }
                }.start()
                startTunnel(mtu, excluded, socketPath, directApps, proxyApps)
            }
            ACTION_STOP -> {
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    private fun startTunnel(
        mtu: Int,
        excludedRoutesRaw: String,
        socketPath: String,
        directApps: List<String>,
        proxyApps: List<String>,
    ) {
        val builder = Builder()
            .setSession("OneBox")
            .addAddress("172.19.0.1", 32)
            .addRoute("0.0.0.0", 0)
            .addRoute("::", 0)
            .addDnsServer("8.8.8.8")
            .addDnsServer("1.1.1.1")
            .setMtu(mtu.coerceIn(576, 65535))
        if (proxyApps.isNotEmpty()) {
            // Allowlist mode: only selected apps go through the tunnel.
            for (pkg in proxyApps) {
                if (pkg.isEmpty() || pkg == packageName) continue
                try {
                    builder.addAllowedApplication(pkg)
                } catch (e: Exception) {
                    Log.w(TAG, "addAllowedApplication failed: $pkg", e)
                }
            }
        } else {
            try {
                // Own app (and the Go core it spawns) must bypass the tunnel.
                builder.addDisallowedApplication(packageName)
            } catch (e: Exception) {
                Log.w(TAG, "addDisallowedApplication failed", e)
            }
            for (pkg in directApps) {
                if (pkg.isEmpty() || pkg == packageName) continue
                try {
                    builder.addDisallowedApplication(pkg)
                } catch (e: Exception) {
                    Log.w(TAG, "addDisallowedApplication failed: $pkg", e)
                }
            }
        }
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            for (route in excludedRoutesRaw.split(Regex("[\\s,;]+"))) {
                val token = route.trim()
                if (token.isEmpty()) continue
                try {
                    builder.excludeRoute(parseIpPrefix(token))
                } catch (e: Exception) {
                    Log.w(TAG, "bad excluded route: $token", e)
                }
            }
        }

        val pfd: ParcelFileDescriptor? = try {
            builder.establish()
        } catch (e: Exception) {
            Log.e(TAG, "establish() failed", e)
            stopSelf()
            return
        }
        if (pfd == null) {
            Log.w(TAG, "establish() returned null")
            stopSelf()
            return
        }

        val fd = pfd.detachFd()
        try {
            pfd.close()
        } catch (_: Exception) {
        }
        sendFdAsync(fd, socketPath)
    }

    private fun parseIpPrefix(route: String): android.net.IpPrefix {
        val slash = route.indexOf('/')
        val addressPart = if (slash > 0) route.substring(0, slash) else route
        val defaultPrefix = if (addressPart.contains(':')) 128 else 32
        val prefix = if (slash > 0) route.substring(slash + 1).toInt() else defaultPrefix
        val address = java.net.InetAddress.getByName(addressPart)
        return android.net.IpPrefix(address, prefix)
    }

    /**
     * Sends the detached tun fd to the Go daemon over a filesystem LocalSocket.
     * Retries briefly because the core may still be binding its Unix socket.
     */
    private fun sendFdAsync(fd: Int, socketPath: String) {
        Thread {
            val deadline = System.currentTimeMillis() + 10_000
            var socket: android.net.LocalSocket? = null
            while (System.currentTimeMillis() < deadline) {
                try {
                    val s = android.net.LocalSocket()
                    s.connect(
                        android.net.LocalSocketAddress(
                            socketPath,
                            android.net.LocalSocketAddress.Namespace.FILESYSTEM,
                        )
                    )
                    socket = s
                    break
                } catch (e: Exception) {
                    try {
                        Thread.sleep(100)
                    } catch (_: InterruptedException) {
                    }
                }
            }
            if (socket == null) {
                Log.e(TAG, "cannot connect tun socket at $socketPath")
                try {
                    ParcelFileDescriptor.adoptFd(fd).close()
                } catch (_: Exception) {
                }
                return@Thread
            }
            var sendPfd: ParcelFileDescriptor? = null
            try {
                val p = ParcelFileDescriptor.adoptFd(fd)
                sendPfd = p
                socket.setFileDescriptorsForSend(arrayOf(p.fileDescriptor))
                val out = socket.outputStream
                out.write(byteArrayOf(1))
                out.flush()
                Log.i(TAG, "tun fd sent to core at $socketPath")
            } catch (e: Exception) {
                Log.e(TAG, "failed to send tun fd", e)
            } finally {
                try {
                    sendPfd?.close()
                } catch (_: Exception) {
                }
                try {
                    socket.close()
                } catch (_: Exception) {
                }
            }
        }.start()
    }

    private fun createChannel() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            val manager = getSystemService(android.app.NotificationManager::class.java)
            val channel = android.app.NotificationChannel(
                CHANNEL_ID,
                "OneBox VPN",
                android.app.NotificationManager.IMPORTANCE_LOW,
            )
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(title: String, text: String): android.app.Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java)
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val contentIntent = android.app.PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            android.app.Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(this)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_vpn)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(contentIntent)
            .setOnlyAlertOnce(true)
            .setOngoing(true)
            .build()
    }

    private fun startForegroundCompat(notification: android.app.Notification) {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun applyNotification(title: String, text: String) {
        notificationTitle = title
        notificationText = text
        try {
            val manager = getSystemService(android.app.NotificationManager::class.java)
            manager.notify(NOTIFICATION_ID, buildNotification(title, text))
        } catch (e: Exception) {
            Log.w(TAG, "notify failed", e)
        }
    }

    override fun onDestroy() {
        instance = null
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    companion object {
        const val ACTION_START = "com.strela.onebox.vpn.START"
        const val ACTION_BOOT = "com.strela.onebox.vpn.BOOT"
        const val ACTION_STOP = "com.strela.onebox.vpn.STOP"
        const val EXTRA_MTU = "mtu"
        const val EXTRA_EXCLUDED_ROUTES = "excludedRoutes"
        const val EXTRA_DIRECT_APPS = "directApps"
        const val EXTRA_PROXY_APPS = "proxyApps"
        const val EXTRA_TUN_SOCKET = "tunSocket"
        private const val CHANNEL_ID = "onebox_vpn"
        private const val NOTIFICATION_ID = 1
        private const val TAG = "OneBoxVpn"

        @Volatile
        private var instance: OneBoxVpnService? = null

        fun updateNotification(title: String, text: String) {
            instance?.applyNotification(title, text)
        }
    }
}
