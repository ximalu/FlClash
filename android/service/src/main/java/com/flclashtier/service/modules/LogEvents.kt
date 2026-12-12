package com.flclashtier.service.modules

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.NetworkInfo
import android.net.wifi.WifiManager
import android.os.BatteryManager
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
                            WifiManager.NETWORK_STATE_CHANGED_ACTION -> onWifiNetwork(intent)
                            Intent.ACTION_SCREEN_ON -> onScreen(true)
                            Intent.ACTION_SCREEN_OFF -> onScreen(false)
                            Intent.ACTION_AIRPLANE_MODE_CHANGED -> onAirplane(intent)
                            PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED -> onDoze()
                            PowerManager.ACTION_POWER_SAVE_MODE_CHANGED -> onPowerSave()
                            Intent.ACTION_POWER_CONNECTED -> emit("[power] charger=on")
                            Intent.ACTION_POWER_DISCONNECTED -> emit("[power] charger=off")
                            Intent.ACTION_MY_PACKAGE_REPLACED -> emit("[app] upgraded")
                        }
                    } catch (_: Throwable) {
                        // 观测不得影响主流程
                    }
                }
            }
            val filter = IntentFilter().apply {
                addAction(WifiManager.WIFI_STATE_CHANGED_ACTION)
                addAction(WifiManager.NETWORK_STATE_CHANGED_ACTION)
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_AIRPLANE_MODE_CHANGED)
                addAction(PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED)
                addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
                addAction(Intent.ACTION_POWER_CONNECTED)
                addAction(Intent.ACTION_POWER_DISCONNECTED)
                addAction(Intent.ACTION_MY_PACKAGE_REPLACED)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                app.registerReceiver(r, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                app.registerReceiver(r, filter)
            }
            receiver = r
            // 起跑基线：没有它，日志里第一条状态事件之前的现场只能靠猜。
            emit("[sys] start " + snapshot())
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

    private fun onWifiNetwork(intent: Intent) {
        @Suppress("DEPRECATION")
        val ni: NetworkInfo = intent.getParcelableExtra(WifiManager.EXTRA_NETWORK_INFO) ?: return
        @Suppress("DEPRECATION")
        val st = ni.state?.name ?: "UNKNOWN"
        emit("[wifi] net=$st")
    }

    private fun onAirplane(intent: Intent) {
        val on = intent.getBooleanExtra("state", false)
        emit("[sys] airplane=${if (on) 1 else 0}")
    }

    private fun onDoze() {
        val idle = runCatching {
            context?.getSystemService<PowerManager>()?.isDeviceIdleMode == true
        }.getOrDefault(false)
        emit("[power] doze=${if (idle) 1 else 0}")
    }

    private fun onPowerSave() {
        val save = runCatching {
            context?.getSystemService<PowerManager>()?.isPowerSaveMode == true
        }.getOrDefault(false)
        emit("[power] powersave=${if (save) 1 else 0}")
    }

    /** 当前系统状态的一行快照（只在启动时写一次）。 */
    private fun snapshot(): String {
        val pm = context?.getSystemService<PowerManager>()
        val wm = context?.getSystemService<WifiManager>()
        val bm = context?.getSystemService<BatteryManager>()
        val wifi = runCatching { wm?.isWifiEnabled == true }.getOrDefault(false)
        val screen = runCatching { pm?.isInteractive == true }.getOrDefault(false)
        val doze = runCatching { pm?.isDeviceIdleMode == true }.getOrDefault(false)
        val save = runCatching { pm?.isPowerSaveMode == true }.getOrDefault(false)
        val chg = runCatching {
            bm?.isCharging == true
        }.getOrDefault(false)
        return "wifi=${if (wifi) 1 else 0} screen=${if (screen) 1 else 0}" +
            " doze=${if (doze) 1 else 0} powersave=${if (save) 1 else 0} charger=${if (chg) 1 else 0}"
    }

    /** 推给 shell 侧核心，由 Go 打时间戳并落 zt-events 流（[SYS] 标签）。失败静默。 */
    private fun emit(msg: String) {
        val escaped = msg.replace("\\", "\\\\").replace("\"", "\\\"")
        val json = "{\"method\":\"ztEvent\",\"arguments\":{\"msg\":\"$escaped\"}}"
        runCatching { Core.invokeMethod(json) {} }
    }
}
