package com.flclashtier.service.modules

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.os.BatteryManager
import com.flclashtier.core.Core
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import androidx.core.content.getSystemService
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * 应用/系统侧诊断快照（2026-11-24 用户要求：日志要能回答「当时手机是什么状态」）。
 *
 * 数据面故障（ZT 帧不动）经常与手机侧状态强相关：换网、熄屏 / Doze、省电模式、
 * VPN 重建、DNS 变化、captive portal……这些在 Go 侧看不到，只有
 * Context / ConnectivityManager / PowerManager 才知道，所以由这里负责，
 * 每隔一段时间（以及每次网络回调）往 `<files>/logs/app-diag.log` 追加一行 JSON，
 * 导出日志时一起带上。
 *
 * 约束：诊断代码绝不允许影响主流程 —— 全部异常吞掉，写入失败静默放弃。
 */
internal object DiagApp {
    private const val MAX_BYTES = 2 * 1024 * 1024
    private const val PERIOD_MS = 60_000L

    /**
     * 由 PhysicalNetworkTracker 注册，把「当前 ZT 承载网 / 绑定失败次数」带进快照。
     * Kotlin 的 GlobalState.log 不进用户导出的日志，所以这类状态只能走这里（#15）。
     */
    @Volatile
    var ztStateProvider: (() -> String?)? = null

    private val lock = Any()
    private val tsFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US)

    /**
     * 0.9.37：app-diag 的 `t` 必须带显式时区偏移（`+08:00`）。
     * 以前只写本地时间、无偏移，而 `zt-events.log` 行首是 UTC（`…Z`）—— 两套时间戳
     * 对不齐就是换网时间线错位的源头（与 #34 同类）。偏移按设备时区实时计算，
     * 不写死 +08:00，手机换时区时仍然正确。
     */
    private fun offsetSuffix(now: Date): String {
        val offsetMin = TimeZone.getDefault().getOffset(now.time) / 60000
        val abs = if (offsetMin < 0) -offsetMin else offsetMin
        return String.format(
            Locale.US,
            "%c%02d:%02d",
            if (offsetMin < 0) '-' else '+',
            abs / 60,
            abs % 60,
        )
    }
    private var handler: Handler? = null
    private var tick: Runnable? = null

    fun dump(context: Context, tag: String) = dump(context, tag, null)

    /** 带自定义字段的快照（如地址筛选的三个计数）；note 会作为 JSON 的 note 字段落盘。 */
    fun dump(context: Context, tag: String, note: String?) {
        try {
            val app = context.applicationContext
            val line = build(app, tag, note)
            synchronized(lock) { append(app, line) }
        } catch (_: Throwable) {
            // 诊断不能影响主流程
        }
    }

    /** 周期性快照（VPN 服务运行期间由 NetworkObserveModule 启停）。 */
    fun startPeriodic(context: Context) {
        stopPeriodic()
        try {
            val app = context.applicationContext
            val h = Handler(Looper.getMainLooper())
            val r = object : Runnable {
                override fun run() {
                    dump(app, "periodic")
                    h.postDelayed(this, PERIOD_MS)
                }
            }
            handler = h
            tick = r
            h.postDelayed(r, PERIOD_MS)
        } catch (_: Throwable) {
        }
    }

    fun stopPeriodic() {
        try {
            handler?.let { h -> tick?.let { h.removeCallbacks(it) } }
        } catch (_: Throwable) {
        } finally {
            handler = null
            tick = null
        }
    }

    private fun append(app: Context, line: String) {
        // 统一归档：交给 Go 决定落哪（管线开 → zt-diag 流；未开 → 备用文件）。
        // Kotlin 不再自己维护 app-diag.log 的轮转。
        val sent = runCatching {
            val json = "{\"method\":\"appDiag\",\"arguments\":{\"line\":${jsonString(line)}}}"
            Core.invokeMethod(json) {}
            true
        }.getOrDefault(false)
        if (!sent) {
            // 通道本身不可用（极少见）：保留原始一行，不做轮转。
            runCatching {
                val dir = File(app.filesDir, "logs")
                if (!dir.exists()) dir.mkdirs()
                File(dir, "app-diag.log").appendText(line + "\n")
            }
        }
    }

    private fun jsonString(s: String): String {
        val sb = StringBuilder(s.length + 16)
        sb.append('"')
        for (c in s) {
            when (c) {
                '"' -> sb.append("\\\"")
                '\\' -> sb.append("\\\\")
                '\n' -> sb.append("\\n")
                '\r' -> sb.append("\\r")
                else -> sb.append(c)
            }
        }
        sb.append('"')
        return sb.toString()
    }

    private fun build(app: Context, tag: String, note: String?): String {
        val cm = app.getSystemService<ConnectivityManager>()
        val pm = app.getSystemService<PowerManager>()
        val sb = StringBuilder(512)
        val now = Date()
        sb.append("{\"t\":\"").append(tsFormat.format(now)).append(offsetSuffix(now)).append('"')
        sb.append(",\"tag\":\"").append(tag).append('"')
        sb.append(",\"sdk\":").append(Build.VERSION.SDK_INT)
        sb.append(",\"uptimeMs\":").append(SystemClock.elapsedRealtime())
        sb.append(",\"screenOn\":").append(if (pm?.isInteractive == true) "true" else "false")
        sb.append(",\"powerSave\":").append(if (pm?.isPowerSaveMode == true) "true" else "false")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            sb.append(",\"deviceIdle\":").append(if (pm?.isDeviceIdleMode == true) "true" else "false")
        }
        sb.append(",\"battery\":").append(battery(app))
        sb.append(",\"charging\":").append(if (charging(app)) "true" else "false")

        val active = cm?.activeNetwork
        sb.append(",\"active\":").append(describeNetwork(cm, active))
        sb.append(",\"nets\":[")
        var first = true
        try {
            cm?.allNetworks?.forEach { n ->
                if (!first) sb.append(',')
                first = false
                sb.append(describeNetwork(cm, n))
            }
        } catch (_: Throwable) {
        }
        sb.append(']')
        val zt = try {
            ztStateProvider?.invoke()
        } catch (_: Throwable) {
            null
        }
        if (zt != null) sb.append(",\"zt\":").append(zt)
        if (!note.isNullOrEmpty()) sb.append(",\"note\":\"").append(escapeJson(note)).append('"')
        sb.append('}')
        return sb.toString()
    }

    private fun escapeJson(s: String): String {
        val out = StringBuilder(s.length + 16)
        for (c in s) {
            when (c) {
                '\\' -> out.append("\\\\")
                '"' -> out.append("\\\"")
                '\n', '\r' -> out.append(' ')
                else -> out.append(c)
            }
        }
        return out.toString()
    }

    private fun describeNetwork(cm: ConnectivityManager?, network: Network?): String {
        if (cm == null || network == null) return "null"
        val sb = StringBuilder(160)
        sb.append('{')
        val caps = try {
            cm.getNetworkCapabilities(network)
        } catch (_: Throwable) {
            null
        }
        val lp = try {
            cm.getLinkProperties(network)
        } catch (_: Throwable) {
            null
        }
        sb.append("\"transports\":[").append(transports(caps)).append(']')
        sb.append(",\"validated\":").append(if (caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true) "true" else "false")
        sb.append(",\"internet\":").append(if (caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true) "true" else "false")
        sb.append(",\"notMetered\":").append(if (caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == true) "true" else "false")
        if (caps != null) {
            sb.append(",\"downKbps\":").append(caps.linkDownstreamBandwidthKbps)
            sb.append(",\"upKbps\":").append(caps.linkUpstreamBandwidthKbps)
        }
        sb.append(",\"iface\":").append('"').append(lp?.interfaceName ?: "").append('"')
        sb.append(",\"mtu\":").append(ifaceMtu(lp))
        sb.append(",\"dns\":[").append(dns(lp)).append(']')
        // 2026-11-27：把每张网络的全球单播地址也写出来 —— 日志里一眼就能看出
        // 「当前网络到底有没有 v6」（hasIpv6），不用再从 DNS 名单里推断。
        val addrs = linkAddrs(lp)
        sb.append(",\"addrs\":[").append(addrs.joinToString(",") { "\"$it\"" }).append(']')
        sb.append(",\"hasIpv6\":").append(if (addrs.any { it.contains(':') }) "true" else "false")
        sb.append('}')
        return sb.toString()
    }

    internal fun transports(caps: NetworkCapabilities?): String {
        if (caps == null) return ""
        val out = mutableListOf<String>()
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) out += "\"wifi\""
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) out += "\"cellular\""
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) out += "\"ethernet\""
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH)) out += "\"bluetooth\""
        if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) out += "\"vpn\""
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            caps.hasTransport(NetworkCapabilities.TRANSPORT_USB)
        ) {
            out += "\"usb\""
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM &&
            caps.hasTransport(NetworkCapabilities.TRANSPORT_SATELLITE)
        ) {
            out += "\"satellite\""
        }
        return out.joinToString(",")
    }

    private fun ifaceMtu(lp: LinkProperties?): Int = try {
        lp?.mtu ?: 0
    } catch (_: Throwable) {
        0
    }

    private fun dns(lp: LinkProperties?): String = try {
        lp?.dnsServers?.joinToString(",") { "\"${it.hostAddress ?: ""}\"" } ?: ""
    } catch (_: Throwable) {
        ""
    }

    /** 全球单播地址（排除 loopback / link-local / ULA），用于判断这张网络有没有可用 v6。 */
    private fun linkAddrs(lp: LinkProperties?): List<String> = try {
        lp?.linkAddresses?.mapNotNull { la ->
            val a = la.address
            val ula = a is java.net.Inet6Address && (a.address[0].toInt() and 0xfe) == 0xfc
            if (a.isLoopbackAddress || a.isLinkLocalAddress || ula) null else a.hostAddress
        }?.distinct().orEmpty()
    } catch (_: Throwable) {
        emptyList()
    }

    private fun battery(context: Context): Int {
        return try {
            val bm = context.getSystemService<BatteryManager>()
            bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY) ?: -1
        } catch (_: Throwable) {
            -1
        }
    }

    private fun charging(context: Context): Boolean {
        return try {
            val intent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
            status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL
        } catch (_: Throwable) {
            false
        }
    }
}
