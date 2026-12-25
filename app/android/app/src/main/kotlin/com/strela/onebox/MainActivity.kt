package com.strela.onebox

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pendingVpnResult: MethodChannel.Result? = null
    private var linkChannel: MethodChannel? = null
    private var pendingLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Capture the launch link before super.onCreate attaches Flutter so
        // Dart can pull it via getInitialLink without racing the channel.
        handleDeepLinkIntent(intent)
        super.onCreate(savedInstanceState)
        requestNotificationPermission()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleDeepLinkIntent(intent)
    }

    private fun handleDeepLinkIntent(intent: Intent?) {
        val data = intent?.data ?: return
        if (!data.scheme.equals("onebox", ignoreCase = true)) return
        val link = data.toString()
        val channel = linkChannel
        if (channel != null) {
            channel.invokeMethod("link", link)
        } else {
            pendingLink = link
        }
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED) return
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFICATIONS)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_PREPARE_VPN) {
            val pending = pendingVpnResult
            pendingVpnResult = null
            pending?.success(resultCode == Activity.RESULT_OK)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "onebox/vpn")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "prepareVpn" -> prepareVpn(result)
                    "hasVpnPermission" -> {
                        result.success(VpnService.prepare(this) == null)
                    }
                    "startVpn" -> {
                        val mtu = call.argument<Int>("mtu") ?: 1500
                        val excluded = call.argument<String>("excludedRoutes") ?: ""
                        val directApps = call.argument<List<String>>("directApps") ?: emptyList()
                        val proxyApps = call.argument<List<String>>("proxyApps") ?: emptyList()
                        startVpnService(mtu, excluded, directApps, proxyApps)
                        result.success(null)
                    }
                    "listApps" -> listApps(result)
                    "stopVpn" -> {
                        stopService(Intent(this, OneBoxVpnService::class.java))
                        result.success(null)
                    }
                    "updateNotification" -> {
                        val title = call.argument<String>("title") ?: "OneBox"
                        val text = call.argument<String>("text") ?: ""
                        OneBoxVpnService.updateNotification(title, text)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "onebox/links").also { channel ->
            linkChannel = channel
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialLink" -> {
                        val link = pendingLink
                        pendingLink = null
                        result.success(link)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "onebox/core")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCorePaths" -> {
                        val dir = applicationInfo.nativeLibraryDir
                        result.success(
                            mapOf(
                                "coreLibraryPath" to File(dir, "libonebox_core.so").absolutePath,
                                "xrayPath" to File(dir, "libonebox_xray.so").absolutePath,
                            )
                        )
                    }
                    "stopCore" -> {
                        CoreBridge.stop()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun prepareVpn(result: MethodChannel.Result) {
        val intent = VpnService.prepare(this)
        if (intent == null) {
            result.success(true)
            return
        }
        pendingVpnResult?.success(false)
        pendingVpnResult = result
        try {
            startActivityForResult(intent, REQUEST_PREPARE_VPN)
        } catch (e: Exception) {
            pendingVpnResult = null
            result.error("VPN_PREPARE", e.message, null)
        }
    }

    private fun listApps(result: MethodChannel.Result) {
        try {
            val pm = packageManager
            val intent = Intent(Intent.ACTION_MAIN, null).addCategory(Intent.CATEGORY_LAUNCHER)
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                pm.queryIntentActivities(intent, 0)
            }
            val apps = resolved
                .mapNotNull { info ->
                    val pkg = info.activityInfo?.packageName ?: return@mapNotNull null
                    if (pkg == packageName) return@mapNotNull null
                    val label = try {
                        info.loadLabel(pm).toString()
                    } catch (_: Exception) {
                        pkg
                    }
                    mapOf("packageName" to pkg, "label" to label)
                }
                .distinctBy { it["packageName"] }
                .sortedBy { (it["label"] ?: "").lowercase() }
            result.success(apps)
        } catch (e: Exception) {
            result.error("LIST_APPS", e.message, null)
        }
    }

    private fun startVpnService(
        mtu: Int,
        excludedRoutes: String,
        directApps: List<String>,
        proxyApps: List<String>,
    ) {
        val socket = File(filesDir, "tun.sock").absolutePath
        val intent = Intent(this, OneBoxVpnService::class.java)
            .setAction(OneBoxVpnService.ACTION_START)
            .putExtra(OneBoxVpnService.EXTRA_MTU, mtu)
            .putExtra(OneBoxVpnService.EXTRA_EXCLUDED_ROUTES, excludedRoutes)
            .putExtra(OneBoxVpnService.EXTRA_DIRECT_APPS, ArrayList(directApps))
            .putExtra(OneBoxVpnService.EXTRA_PROXY_APPS, ArrayList(proxyApps))
            .putExtra(OneBoxVpnService.EXTRA_TUN_SOCKET, socket)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    companion object {
        private const val REQUEST_PREPARE_VPN = 1001
        private const val REQUEST_NOTIFICATIONS = 1002
    }
}
