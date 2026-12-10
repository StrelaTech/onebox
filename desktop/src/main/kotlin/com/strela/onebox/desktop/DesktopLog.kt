package com.strela.onebox.desktop

import androidx.compose.runtime.mutableStateListOf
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

        private val buffer = StringBuilder()

        override fun write(b: Int) {
            original.write(b)
            val ch = b.toChar()
            synchronized(buffer) {
                if (ch == '\n') {
                    append(buffer.toString())
                    buffer.setLength(0)
                } else {
                    buffer.append(ch)
                }
            }
        }

        override fun write(bytes: ByteArray, off: Int, len: Int) {
            original.write(bytes, off, len)
            synchronized(buffer) {
                for (i in off until off + len) {
                    val ch = bytes[i].toInt().toChar()
                    if (ch == '\n') {
                        append(buffer.toString())
                        buffer.setLength(0)
                    } else {
                        buffer.append(ch)
                    }
                }
            }
        }

        override fun flush() {
            original.flush()
            synchronized(buffer) {
                if (buffer.isNotEmpty()) {
                    append(buffer.toString())
                    buffer.setLength(0)
                }
            }
        }
    }
}
