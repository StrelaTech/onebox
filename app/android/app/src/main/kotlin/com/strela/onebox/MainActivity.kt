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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestNotificationPermission()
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
                        startVpnService(mtu, excluded)
                        result.success(null)
                    }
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "onebox/core")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startCore" -> {
                        val dataDir = call.argument<String>("dataDir") ?: ""
                        val tunSocket = call.argument<String>("tunSocket")
                            ?: File(filesDir, "tun.sock").absolutePath
                        CoreProcess.start(this, dataDir, tunSocket, autoStart = false) { map, code, message ->
                            if (map != null) {
                                result.success(map)
                            } else {
                                result.error(code ?: "CORE_START", message, null)
                            }
                        }
                    }
                    "stopCore" -> {
                        CoreProcess.stop()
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

    private fun startVpnService(mtu: Int, excludedRoutes: String) {
        val socket = CoreProcess.tunSocketPath.ifEmpty {
            File(filesDir, "tun.sock").absolutePath
        }
        val intent = Intent(this, OneBoxVpnService::class.java)
            .setAction(OneBoxVpnService.ACTION_START)
            .putExtra(OneBoxVpnService.EXTRA_MTU, mtu)
            .putExtra(OneBoxVpnService.EXTRA_EXCLUDED_ROUTES, excludedRoutes)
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
