package com.flclashtier.service.modules

import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress

/**
 * 本地地址筛选策略（2026-11-28，issue #37）。
 *
 * 为什么要有这个文件：0.9.30 起我们把「当前优选网络的本地地址」注册给 ZT core，
 * 但当时的过滤条件是
 *
 *     !isLoopbackAddress && !isLinkLocalAddress && !isSiteLocalAddress && !ula
 *
 * 而 [java.net.InetAddress.isSiteLocalAddress] 在 **IPv4 上就是 RFC1918**（10/8、
 * 172.16/12、192.168/16），于是家宽 192.168.x 与蜂窝 10.x 的 IPv4 地址全被丢掉 ——
 * 现场日志 114/114 次都是 `v4=0`，core 只知道我们的 IPv6 身份。
 *
 * 判定依据不取「看起来可路由」，而取 **core 自己接受什么**：
 * ZT 1.16.2 `node/Path.hpp::isAddressValidForPath()` 只接受 ipScope 为
 * PRIVATE / PSEUDOPRIVATE / SHARED / GLOBAL 的地址；`node/InetAddress.cpp::ipScope()` 里
 *   10/8、172.16/12、192.168/16、100.64/10 -> PRIVATE（可接受）
 *   fc00::/7（ULA）               -> PRIVATE（可接受）
 *   fe80::/10、169.254/16         -> LINK_LOCAL（拒绝）
 *   127/8、::1                    -> LOOPBACK（拒绝）
 *   ff00::/8、224/4               -> MULTICAST（拒绝）
 * 所以这里**只**排除 core 必然拒绝的类型 + 已废弃的 IPv6 site-local（fec0::/10），
 * 私有 IPv4 / CGNAT / ULA / 全球单播一律保留。
 *
 * 本文件保持纯 JVM 依赖（只用 java.net），以便脱离 Android 离线编译验证。
 */
internal object LocalAddrPolicy {

    /** 地址种类，仅用于日志可读性。 */
    enum class Kind(val tag: String) {
        V4_PRIVATE("v4-private"),
        V4_CGNAT("v4-cgnat"),
        V4_GLOBAL("v4-global"),
        V6_ULA("v6-ula"),
        V6_GLOBAL("v6-global"),
        V6_OTHER("v6-other"),
    }

    /** 一次筛选的结果。`keep` 是交给 core 的地址（保持原顺序、已去重）。 */
    class Selection(
        val discovered: List<InetAddress>,
        val keep: List<String>,
        val rejected: List<Pair<String, String>>,
    ) {
        val keptV4: Int get() = keep.count { !it.contains(':') }
        val keptV6: Int get() = keep.size - keptV4
        val discoveredV4: Int get() = discovered.count { it is Inet4Address }
        val discoveredV6: Int get() = discovered.count { it is Inet6Address }
        val payload: String get() = keep.joinToString(",")

        /** 一行可读摘要，写进 app-diag.log 的 note 字段。 */
        fun note(): String {
            val kinds = keep.joinToString(" ") { a -> "$a(${describeText(a)})" }
            val rej = rejected.joinToString(" ") { (a, why) -> "$a($why)" }
            return "sel discovered=${discovered.size} (v4=$discoveredV4 v6=$discoveredV6)" +
                " kept=${keep.size} (v4=$keptV4 v6=$keptV6) payload=[$payload]" +
                " kinds=[$kinds] rejected=[$rej]"
        }

        private fun describeText(text: String): String =
            try {
                describe(InetAddress.getByName(text))
            } catch (_: Throwable) {
                "?"
            }
    }

    /** IPv6 site-local（fec0::/10，RFC 3879 已废弃）：core 会当 GLOBAL 处理，故在这里排除。 */
    fun isIpv6SiteLocal(a: InetAddress): Boolean {
        if (a !is Inet6Address) return false
        val b = a.address
        return b.size == 16 && (b[0].toInt() and 0xFF) == 0xFE && (b[1].toInt() and 0xC0) == 0xC0
    }

    private fun isUla(a: InetAddress): Boolean {
        if (a !is Inet6Address) return false
        val b = a.address
        return b.size == 16 && (b[0].toInt() and 0xFE) == 0xFC
    }

    /** 返回 null 表示保留；否则返回排除原因（用于日志）。 */
    fun rejectReason(a: InetAddress): String? = when {
        a.isAnyLocalAddress -> "unspecified"
        a.isLoopbackAddress -> "loopback"
        a.isLinkLocalAddress -> "link-local"
        a.isMulticastAddress -> "multicast"
        isIpv6SiteLocal(a) -> "v6-site-local"
        else -> null
    }

    fun describe(a: InetAddress): String = when {
        a is Inet4Address -> {
            val b = a.address
            val b0 = b[0].toInt() and 0xFF
            val b1 = b[1].toInt() and 0xFF
            when {
                b0 == 10 -> Kind.V4_PRIVATE.tag
                b0 == 172 && b1 in 16..31 -> Kind.V4_PRIVATE.tag
                b0 == 192 && b1 == 168 -> Kind.V4_PRIVATE.tag
                b0 == 100 && b1 in 64..127 -> Kind.V4_CGNAT.tag
                else -> Kind.V4_GLOBAL.tag
            }
        }
        a is Inet6Address -> if (isUla(a)) Kind.V6_ULA.tag else Kind.V6_GLOBAL.tag
        else -> Kind.V6_OTHER.tag
    }

    /** 主入口：discovered 是某张网络报上来的全部链路地址（未过滤）。 */
    fun select(discovered: List<InetAddress>): Selection {
        val keep = ArrayList<String>(discovered.size)
        val rejected = ArrayList<Pair<String, String>>(discovered.size)
        for (a in discovered) {
            val why = rejectReason(a)
            val text = a.hostAddress
            if (why != null) {
                rejected.add(Pair(text ?: a.toString(), why))
                continue
            }
            if (text.isNullOrEmpty()) {
                rejected.add(Pair(a.toString(), "no-text"))
                continue
            }
            if (!keep.contains(text)) keep.add(text)
        }
        return Selection(discovered, keep, rejected)
    }
}
