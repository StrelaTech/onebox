package com.strela.onebox.api

/**
 * Уже созданный платформенный tun-интерфейс, который ядро забирает себе.
 *
 * Android и Linux отдают ядру файловый дескриптор ([Descriptor]), а Windows
 * работает через именованный адаптер Wintun ([Named]). Ядро решает, как его
 * открыть; прослойка и UI тип не разбирают.
 */
sealed interface TunDevice {

    /** MTU интерфейса — ядру нужен для согласования пакетов. */
    val mtu: Int

    /** POSIX tun: файловый дескриптор, владение переходит ядру. */
    data class Descriptor(
        val fd: Int,
        override val mtu: Int = 1500,
    ) : TunDevice

    /** Именованный адаптер (Windows/Wintun): ядро открывает его по имени. */
    data class Named(
        val name: String,
        override val mtu: Int = 1500,
    ) : TunDevice
}
