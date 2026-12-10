package com.strela.onebox.vpn.linux

import com.sun.jna.Library
import com.sun.jna.Memory
import com.sun.jna.Native
import com.sun.jna.Pointer

/**
 * Минимальная обёртка над /dev/net/tun.
 *
 * Создание tun-интерфейса — это `open("/dev/net/tun")` + `ioctl(TUNSETIFF)`.
 * В Java нет ioctl, поэтому используется JNA (libc). Возвращённый fd ядро
 * (xray) забирает себе и читает/пишет пакеты напрямую.
 */
internal object LinuxTun {

    private const val DEV_NET_TUN = "/dev/net/tun"
    private const val O_RDWR = 0x0002

    // include/uapi/linux/if_tun.h
    private const val TUNSETIFF = 0x400454caL
    private const val IFF_TUN = 0x0001
    private const val IFF_NO_PI = 0x1000

    /** sizeof(struct ifreq) на типичной Linux-платформе (x86_64/aarch64). */
    private const val IFREQ_SIZE = 40
    private const val IFNAMSIZ = 16

    private interface LibC : Library {
        fun open(path: String, flags: Int): Int

        fun close(fd: Int): Int

        fun ioctl(fd: Int, request: Long, arg: Pointer): Int
    }

    private val libc: LibC by lazy { Native.load("c", LibC::class.java) }

    /**
     * Создаёт tun-интерфейс с именем [name] (до 15 символов) и возвращает fd.
     * Интерфейс непостоянный: исчезает, когда закрывается последний fd.
     */
    fun open(name: String): Int {
        require(name.length in 1..(IFNAMSIZ - 1)) { "недопустимое имя tun: $name" }

        val fd = libc.open(DEV_NET_TUN, O_RDWR)
        if (fd < 0) {
            throw IllegalStateException(
                "не удалось открыть $DEV_NET_TUN (errno=${Native.getLastError()}); " +
                    "нужны права root/CAP_NET_ADMIN"
            )
        }

        val ifreq = Memory(IFREQ_SIZE.toLong())
        ifreq.clear()
        val nameBytes = name.toByteArray(Charsets.UTF_8)
        ifreq.write(0, nameBytes, 0, nameBytes.size)
        // flags лежит сразу после char ifr_name[16].
        ifreq.setShort(IFNAMSIZ.toLong(), (IFF_TUN or IFF_NO_PI).toShort())

        val rc = libc.ioctl(fd, TUNSETIFF, ifreq)
        if (rc < 0) {
            val errno = Native.getLastError()
            libc.close(fd)
            throw IllegalStateException("ioctl(TUNSETIFF) не удался (errno=$errno)")
        }
        return fd
    }

    fun close(fd: Int) {
        if (fd >= 0) runCatching { libc.close(fd) }
    }
}
