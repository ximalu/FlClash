package com.flclashtier.service.modules

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.wifi.WifiManager
import android.os.Build
import android.os.PowerManager
import androidx.core.content.getSystemService
import com.flclashtier.core.Core

/**
 * 系统状态事件（0.9.38 观测面 A/B）。
 *
 * 只记「变化」，不轮询：WiFi 用 WIFI_STATE_CHANGED_ACTION（`ACCESS_WIFI_STATE` 是
 * normal 权限，manifest 已声明，无需运行时授权），屏幕用 ACTION_SCREEN_ON/OFF，
 * Doze 读 `isDeviceIdleMode()`。
 *
 * 为什么不用网络回执：换网实验的被测变量就是「对端是否可达」，走网络的回执会在
 * 链路坏的时候丢失（幸存者偏差）；本地事件不受网络影响，且由 Go 侧打时间戳，
 * 与 `[ZT-SWITCH]` / rebind 行同一个时钟、同一个 zt-events.log。
 *
 * 纯观测：任何异常都被吞掉，绝不影响 VPN 主流程。
 */
internal object LogEvents {
    private var context: Context? = null
    private var receiver: BroadcastReceiver? = null
    private var lastWifiState = Int.MIN_VALUE
    private var lastScreenOn: Boolean? = null

    fun start(ctx: Context) {
        stop()
        try {
            val app = ctx.applicationContext
            context = app
            val wm = app.getSystemService<WifiManager>()
            lastWifiState = runCatching { wm?.wifiState ?: Int.MIN_VALUE }.getOrDefault(Int.MIN_VALUE)
            val pm = app.getSystemService<PowerManager>()
            lastScreenOn = runCatching { pm?.isInteractive }.getOrNull()

            val r = object : BroadcastReceiver() {
                override fun onReceive(ctx: Context, intent: Intent) {
                    try {
                        when (intent.action) {
                            WifiManager.WIFI_STATE_CHANGED_ACTION -> onWifiState(intent)
                            Intent.ACTION_SCREEN_ON -> onScreen(true)
                            Intent.ACTION_SCREEN_OFF -> onScreen(false)
                        }
                    } catch (_: Throwable) {
                        // 观测不得影响主流程
                    }
                }
            }
            val filter = IntentFilter().apply {
                addAction(WifiManager.WIFI_STATE_CHANGED_ACTION)
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                app.registerReceiver(r, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                app.registerReceiver(r, filter)
            }
            receiver = r
        } catch (_: Throwable) {
            receiver = null
        }
    }

    fun stop() {
        val r = receiver ?: return
        receiver = null
        try {
            context?.unregisterReceiver(r)
        } catch (_: Throwable) {
        }
        context = null
    }

    private fun onWifiState(intent: Intent) {
        val st = intent.getIntExtra(WifiManager.EXTRA_WIFI_STATE, Int.MIN_VALUE)
        if (st == lastWifiState) return
        lastWifiState = st
        val name = when (st) {
            WifiManager.WIFI_STATE_DISABLED -> "DISABLED"
            WifiManager.WIFI_STATE_DISABLING -> "DISABLING"
            WifiManager.WIFI_STATE_ENABLED -> "ENABLED"
            WifiManager.WIFI_STATE_ENABLING -> "ENABLING"
            else -> "UNKNOWN"
        }
        emit("[wifi] state=$name")
    }

    private fun onScreen(on: Boolean) {
        if (on == lastScreenOn) return
        lastScreenOn = on
        val doze = runCatching {
            context?.getSystemService<PowerManager>()?.isDeviceIdleMode == true
        }.getOrDefault(false)
        emit("[power] screen=${if (on) "on" else "off"} doze=${if (doze) 1 else 0}")
    }

    /** 推给 shell 侧核心，由 Go 打时间戳并落 zt-events.log。失败静默。 */
    private fun emit(msg: String) {
        val escaped = msg.replace("\\", "\\\\").replace("\"", "\\\"")
        val json = "{\"method\":\"ztEvent\",\"arguments\":{\"msg\":\"$escaped\"}}"
        runCatching { Core.invokeMethod(json) {} }
    }
}
