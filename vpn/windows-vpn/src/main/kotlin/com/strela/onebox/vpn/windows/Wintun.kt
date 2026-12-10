package com.strela.onebox.vpn.windows

import com.sun.jna.Library
import com.sun.jna.Native
import com.sun.jna.Pointer
import com.sun.jna.WString

/**
 * Минимальная JNA-обёртка над Wintun.dll (wireguard.com/wintun).
 *
 * Wintun не отдаёт POSIX-подобный fd, поэтому ядру передаётся имя адаптера
 * ([com.strela.onebox.api.TunDevice.Named]); сам адаптер создаётся здесь и
 * живёт, пока открыт handle.
 */
internal object Wintun {

    private interface WintunLibrary : Library {
        fun WintunCreateAdapter(
            name: WString,
            tunnelType: WString,
            requestedGuid: Pointer?,
        ): Pointer?

        fun WintunOpenAdapter(name: WString): Pointer?

        fun WintunCloseAdapter(adapter: Pointer)

        fun WintunGetAdapterLuid(adapter: Pointer, luid: Pointer)
    }

    private val library: WintunLibrary by lazy {
        // Имя DLL без расширения: JNA найдёт wintun.dll рядом с приложением/PATH.
        Native.load("wintun", WintunLibrary::class.java)
    }

    /** Создаёт (или переоткрывает) адаптер [name] и возвращает handle. */
    fun createAdapter(name: String): Pointer {
        val created = library.WintunCreateAdapter(WString(name), WString("OneBox"), null)
        if (created != null) return created

        // Адаптер мог остаться от прошлого запуска — пробуем открыть.
        val opened = library.WintunOpenAdapter(WString(name))
        if (opened != null) return opened

        throw IllegalStateException(
            "WintunCreateAdapter не удался (errno=${Native.getLastError()}); " +
                "проверьте наличие wintun.dll и прав администратора"
        )
    }

    fun closeAdapter(adapter: Pointer) {
        runCatching { library.WintunCloseAdapter(adapter) }
    }
}
