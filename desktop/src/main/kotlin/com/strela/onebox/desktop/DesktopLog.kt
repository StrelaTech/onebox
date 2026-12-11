package com.strela.onebox.desktop

import androidx.compose.runtime.mutableStateListOf
import java.io.ByteArrayOutputStream
import java.io.OutputStream
import java.io.PrintStream

/**
 * Журнал приложения для Compose-UI.
 *
 * Перехватывает stdout/stderr процесса (там пишут ядро и VPN-мост) и хранит
 * строки в snapshot-списке, который читает UI. Запись может идти из любого
 * потока, поэтому доступ синхронизирован.
 */
object DesktopLog {

    private const val MAX_LINES = 2000

    /** Строки журнала; наблюдаются Compose. */
    val lines = mutableStateListOf<String>()

    private val lock = Any()
    private var installed = false

    fun install() {
        synchronized(lock) {
            if (installed) return
            installed = true
            System.setOut(PrintStream(TeeOutputStream(System.out), true))
            System.setErr(PrintStream(TeeOutputStream(System.err), true))
        }
    }

    fun append(text: String) {
        if (text.isEmpty()) return
        synchronized(lock) {
            lines.add(text)
            while (lines.size > MAX_LINES) lines.removeAt(0)
        }
    }

    fun clear() = synchronized(lock) { lines.clear() }

    /**
     * Копирует байты в исходный поток и построчно отдаёт их в журнал.
     * Класс держит собственный буфер — вывод разных потоков не смешивается.
     */
    private class TeeOutputStream(private val original: PrintStream) : OutputStream() {

        // Копим байты, а не символы: stdout/stderr пишут UTF-8, и многобайтные
        // последовательности нельзя декодировать по одному байту. Перевод
        // строки (0x0A) в UTF-8 всегда отдельный байт, поэтому по нему безопасно
        // резать поток на строки.
        private val buffer = ByteArrayOutputStream()

        override fun write(b: Int) {
            original.write(b)
            synchronized(buffer) {
                if (b == '\n'.code) {
                    emit()
                } else {
                    buffer.write(b)
                }
            }
        }

        override fun write(bytes: ByteArray, off: Int, len: Int) {
            original.write(bytes, off, len)
            synchronized(buffer) {
                for (i in off until off + len) {
                    val b = bytes[i].toInt() and 0xFF
                    if (b == '\n'.code) {
                        emit()
                    } else {
                        buffer.write(b)
                    }
                }
            }
        }

        override fun flush() {
            original.flush()
            synchronized(buffer) {
                if (buffer.size() > 0) emit()
            }
        }

        private fun emit() {
            append(buffer.toString(Charsets.UTF_8.name()).trimEnd('\r'))
            buffer.reset()
        }
    }
}
