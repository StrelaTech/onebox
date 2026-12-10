package com.strela.onebox.desktop

import com.strela.onebox.api.ConnectionMode
import com.strela.onebox.api.DesktopPlatformContext
import com.strela.onebox.api.IpType
import com.strela.onebox.api.NetworkOptions
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.api.VpnStatus
import java.awt.BorderLayout
import java.awt.CardLayout
import java.awt.Color
import java.awt.Component
import java.awt.Cursor
import java.awt.Dimension
import java.awt.FlowLayout
import java.awt.Font
import java.awt.GridBagConstraints
import java.awt.GridBagLayout
import java.awt.GridLayout
import java.awt.Insets
import java.awt.event.WindowAdapter
import java.awt.event.WindowEvent
import java.io.OutputStream
import java.io.PrintStream
import javax.swing.BorderFactory
import javax.swing.Box
import javax.swing.BoxLayout
import javax.swing.DefaultListModel
import javax.swing.JButton
import javax.swing.JCheckBox
import javax.swing.JComboBox
import javax.swing.JDialog
import javax.swing.JFileChooser
import javax.swing.JFrame
import javax.swing.JLabel
import javax.swing.JList
import javax.swing.JOptionPane
import javax.swing.JPanel
import javax.swing.JScrollPane
import javax.swing.JSpinner
import javax.swing.JTextArea
import javax.swing.JTextField
import javax.swing.ListCellRenderer
import javax.swing.ListSelectionModel
import javax.swing.SpinnerNumberModel
import javax.swing.SwingUtilities
import javax.swing.Timer
import javax.swing.border.EmptyBorder
import javax.swing.filechooser.FileNameExtensionFilter
import kotlin.math.max

/** Палитра в духе Android-приложения: тёмный фон, синий акцент. */
private object Ui {
    val bg = Color(0x0F1115)
    val surface = Color(0x171A21)
    val surfaceAlt = Color(0x1F232D)
    val border = Color(0x2A2F3A)
    val text = Color(0xE6E8EE)
    val muted = Color(0x8A90A0)
    val primary = Color(0x6C8CFF)
    val success = Color(0x4ADE80)
    val danger = Color(0xFF6B6B)
    val warning = Color(0xF5A524)
}

/**
 * Десктопная оболочка OneBox.
 *
 * Использует тот же фасад [VpnConnector], что и Android-приложение, поэтому
 * UI ничего не знает о ядре: профиль — JSON xray, подключение — через
 * платформенный мост (`LinuxVpnServiceBridge` / `WindowsVpnServiceBridge`).
 */
class DesktopWindow(private val store: DesktopProfileStore) : JFrame("OneBox") {

    private val cards = CardLayout()
    private val content = JPanel(cards).apply { background = Ui.bg }

    private val statusPill = JLabel("ВЫКЛЮЧЕНО").apply {
        isOpaque = true
        foreground = Ui.muted
        background = Ui.surfaceAlt
        font = font.deriveFont(Font.BOLD, 11f)
        border = EmptyBorder(6, 12, 6, 12)
    }
    private val versionLabel = JLabel("…").apply {
        foreground = Ui.muted
        font = font.deriveFont(12f)
    }

    private val connectStatus = JLabel("Не подключено").apply {
        foreground = Ui.text
        font = font.deriveFont(Font.BOLD, 30f)
    }
    private val connectProfile = JLabel("Профиль не выбран").apply {
        foreground = Ui.muted
        font = font.deriveFont(13f)
    }
    private val connectButton = styledButton("Подключиться", accent = true).apply {
        preferredSize = Dimension(220, 46)
        alignmentX = Component.CENTER_ALIGNMENT
    }
    private val details = JLabel(" ").apply {
        foreground = Ui.muted
        font = font.deriveFont(12f)
    }
    private val traffic = JLabel("↑ 0 Б    ↓ 0 Б").apply {
        foreground = Ui.muted
        font = font.deriveFont(12f)
    }

    private val profileModel = DefaultListModel<DesktopProfile>()
    private val profileList = JList(profileModel).apply {
        background = Ui.surface
        foreground = Ui.text
        selectionMode = ListSelectionModel.SINGLE_SELECTION
        cellRenderer = ProfileRenderer()
        fixedCellHeight = 54
    }

    private val modeBox = JComboBox(ConnectionMode.entries.toTypedArray()).apply {
        renderer = EnumRenderer { mode ->
            when (mode) {
                ConnectionMode.TUN -> "TUN — весь трафик"
                ConnectionMode.PROXY -> "Proxy — локальный SOCKS :10808"
                ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
            }
        }
    }
    private val ipTypeBox = JComboBox(IpType.entries.toTypedArray()).apply {
        renderer = EnumRenderer { ip ->
            when (ip) {
                IpType.AUTO -> "Авто"
                IpType.IPV4 -> "Только IPv4"
                IpType.IPV6 -> "Только IPv6"
            }
        }
    }
    private val blockAdsBox = JCheckBox("Блокировать рекламу и трекеры").apply {
        foreground = Ui.text
        isOpaque = false
    }
    private val mtuSpinner = JSpinner(
        SpinnerNumberModel(
            NetworkOptions.DEFAULT_MTU,
            NetworkOptions.MIN_MTU,
            NetworkOptions.MAX_MTU,
            10,
        )
    )
    private val routesField = JTextField().apply {
        background = Ui.surfaceAlt
        foreground = Ui.text
        caretColor = Ui.text
        border = EmptyBorder(8, 10, 8, 10)
    }
    private val killSwitchButton = styledButton("Включить Kill Switch")

    private val logArea = JTextArea().apply {
        isEditable = false
        background = Ui.surface
        foreground = Ui.text
        caretColor = Ui.text
        font = Font(Font.MONOSPACED, Font.PLAIN, 12)
        border = EmptyBorder(10, 12, 10, 12)
        lineWrap = true
        wrapStyleWord = true
    }
    private val logScroll = JScrollPane(logArea).apply {
        border = BorderFactory.createLineBorder(Ui.border)
    }

    private var killSwitchEnabled = false

    init {
        defaultCloseOperation = DO_NOTHING_ON_CLOSE
        minimumSize = Dimension(880, 560)
        setSize(980, 660)
        setLocationRelativeTo(null)
        contentPane.background = Ui.bg

        installLogCapture()

        contentPane.layout = BorderLayout()
        contentPane.add(buildHeader(), BorderLayout.NORTH)
        contentPane.add(buildBody(), BorderLayout.CENTER)

        addWindowListener(object : WindowAdapter() {
            override fun windowClosing(e: WindowEvent) {
                shutdown()
            }
        })

        reloadProfileList()
        loadSettingsIntoForm()
        refresh()
        Timer(500) { refresh() }.start()
    }

    // ── каркас ──────────────────────────────────────────────────────────────

    private fun buildHeader(): JPanel = JPanel(BorderLayout()).apply {
        background = Ui.surface
        border = EmptyBorder(16, 22, 16, 22)
        add(JLabel("OneBox").apply {
            foreground = Ui.text
            font = font.deriveFont(Font.BOLD, 22f)
        }, BorderLayout.WEST)
        add(JPanel(FlowLayout(FlowLayout.RIGHT, 14, 0)).apply {
            isOpaque = false
            add(versionLabel)
            add(statusPill)
        }, BorderLayout.EAST)
    }

    private fun buildBody(): JPanel = JPanel(BorderLayout()).apply {
        background = Ui.bg
        add(buildSidebar(), BorderLayout.WEST)
        content.add(buildConnectPage(), "connect")
        content.add(buildServersPage(), "servers")
        content.add(buildLogsPage(), "logs")
        content.add(buildSettingsPage(), "settings")
        add(content, BorderLayout.CENTER)
    }

    private fun buildSidebar(): JPanel {
        val sidebar = JPanel().apply {
            background = Ui.surface
            layout = BoxLayout(this, BoxLayout.Y_AXIS)
            border = EmptyBorder(18, 14, 18, 14)
            preferredSize = Dimension(210, 0)
        }
        val items = listOf(
            "Подключение" to "connect",
            "Серверы" to "servers",
            "Журнал" to "logs",
            "Настройки" to "settings",
        )
        items.forEach { (label, card) ->
            sidebar.add(navButton(label) {
                cards.show(content, card)
            })
            sidebar.add(Box.createVerticalStrut(6))
        }
        sidebar.add(Box.createVerticalGlue())
        sidebar.add(JLabel("xray-core · десктоп").apply {
            foreground = Ui.muted
            font = font.deriveFont(11f)
        })
        return sidebar
    }

    private fun navButton(label: String, onClick: () -> Unit): JButton =
        styledButton(label).apply {
            alignmentX = Component.LEFT_ALIGNMENT
            maximumSize = Dimension(Int.MAX_VALUE, 42)
            horizontalAlignment = JButton.LEFT
            addActionListener { onClick() }
        }

    // ── Подключение ─────────────────────────────────────────────────────────

    private fun buildConnectPage(): JPanel = JPanel(GridBagLayout()).apply {
        background = Ui.bg
        border = EmptyBorder(32, 40, 32, 40)

        val card = JPanel().apply {
            background = Ui.surface
            layout = BoxLayout(this, BoxLayout.Y_AXIS)
            border = EmptyBorder(36, 44, 36, 44)
        }
        card.add(JLabel("СОСТОЯНИЕ ПОДКЛЮЧЕНИЯ").apply {
            foreground = Ui.muted
            font = font.deriveFont(Font.BOLD, 11f)
            alignmentX = Component.CENTER_ALIGNMENT
        })
        card.add(Box.createVerticalStrut(14))
        connectStatus.alignmentX = Component.CENTER_ALIGNMENT
        card.add(connectStatus)
        card.add(Box.createVerticalStrut(6))
        connectProfile.alignmentX = Component.CENTER_ALIGNMENT
        card.add(connectProfile)
        card.add(Box.createVerticalStrut(26))
        card.add(connectButton)
        card.add(Box.createVerticalStrut(26))
        details.alignmentX = Component.CENTER_ALIGNMENT
        traffic.alignmentX = Component.CENTER_ALIGNMENT
        card.add(details)
        card.add(Box.createVerticalStrut(6))
        card.add(traffic)

        add(card, GridBagConstraints().apply {
            gridx = 0
            gridy = 0
            weightx = 1.0
            weighty = 1.0
            fill = GridBagConstraints.HORIZONTAL
            anchor = GridBagConstraints.CENTER
        })

        connectButton.addActionListener { toggleConnection() }
    }

    // ── Серверы ─────────────────────────────────────────────────────────────

    private fun buildServersPage(): JPanel = JPanel(BorderLayout(18, 0)).apply {
        background = Ui.bg
        border = EmptyBorder(28, 32, 28, 32)

        add(JPanel().apply {
            background = Ui.bg
            layout = BoxLayout(this, BoxLayout.Y_AXIS)
            add(JLabel("Профили").apply {
                foreground = Ui.text
                font = font.deriveFont(Font.BOLD, 22f)
                alignmentX = Component.LEFT_ALIGNMENT
            })
            add(Box.createVerticalStrut(6))
            add(JLabel("JSON-конфиги xray-core. Активный профиль используется для подключения.").apply {
                foreground = Ui.muted
                font = font.deriveFont(12f)
                alignmentX = Component.LEFT_ALIGNMENT
            })
            add(Box.createVerticalStrut(16))
            add(JScrollPane(profileList).apply {
                border = BorderFactory.createLineBorder(Ui.border)
                alignmentX = Component.LEFT_ALIGNMENT
            })
        }, BorderLayout.CENTER)

        add(JPanel().apply {
            background = Ui.bg
            layout = BoxLayout(this, BoxLayout.Y_AXIS)
            add(styledButton("Добавить", accent = true).apply {
                alignmentX = Component.LEFT_ALIGNMENT
                maximumSize = Dimension(150, 40)
                addActionListener { editProfile(null) }
            })
            add(Box.createVerticalStrut(8))
            add(styledButton("Изменить").apply {
                alignmentX = Component.LEFT_ALIGNMENT
                maximumSize = Dimension(150, 40)
                addActionListener { selectedProfile()?.let { editProfile(it) } }
            })
            add(Box.createVerticalStrut(8))
            add(styledButton("Удалить").apply {
                alignmentX = Component.LEFT_ALIGNMENT
                maximumSize = Dimension(150, 40)
                addActionListener { deleteSelectedProfile() }
            })
            add(Box.createVerticalStrut(8))
            add(styledButton("Использовать").apply {
                alignmentX = Component.LEFT_ALIGNMENT
                maximumSize = Dimension(150, 40)
                addActionListener { selectProfile() }
            })
        }, BorderLayout.EAST)
    }

    private fun editProfile(profile: DesktopProfile?) {
        val nameField = JTextField(profile?.name ?: "").apply {
            background = Ui.surfaceAlt
            foreground = Ui.text
            caretColor = Ui.text
            border = EmptyBorder(7, 9, 7, 9)
        }
        val jsonArea = JTextArea(profile?.json ?: "").apply {
            background = Ui.surfaceAlt
            foreground = Ui.text
            caretColor = Ui.text
            font = Font(Font.MONOSPACED, Font.PLAIN, 12)
            border = EmptyBorder(8, 10, 8, 10)
            lineWrap = false
        }
        val panel = JPanel(BorderLayout(0, 8)).apply {
            background = Ui.bg
            preferredSize = Dimension(620, 380)
            add(JPanel(BorderLayout(0, 4)).apply {
                background = Ui.bg
                add(JLabel("Имя профиля").apply { foreground = Ui.muted }, BorderLayout.NORTH)
                add(nameField, BorderLayout.CENTER)
            }, BorderLayout.NORTH)
            add(JScrollPane(jsonArea).apply {
                border = BorderFactory.createLineBorder(Ui.border)
            }, BorderLayout.CENTER)
            add(JPanel(FlowLayout(FlowLayout.LEFT, 8, 0)).apply {
                background = Ui.bg
                add(styledButton("Загрузить из файла").apply {
                    addActionListener {
                        val chooser = JFileChooser().apply {
                            fileFilter = FileNameExtensionFilter("JSON-конфиг", "json", "txt")
                        }
                        if (chooser.showOpenDialog(this@DesktopWindow) == JFileChooser.APPROVE_OPTION) {
                            runCatching {
                                jsonArea.text = java.nio.file.Files.readString(chooser.selectedFile.toPath())
                            }.onFailure { error(it) }
                        }
                    }
                })
            }, BorderLayout.SOUTH)
        }
        val dialog = JOptionPane(
            panel,
            JOptionPane.PLAIN_MESSAGE,
            JOptionPane.OK_CANCEL_OPTION,
            null,
        )
        val result = dialog.createDialog(this, if (profile == null) "Новый профиль" else "Профиль")
        result.isResizable = true
        result.isVisible = true
        val value = dialog.value
        if (value != 0 && value != JOptionPane.OK_OPTION) return
        runCatching {
            store.saveProfile(profile?.name, nameField.text.trim(), jsonArea.text.trim())
        }.onSuccess {
            reloadProfileList()
            refresh()
        }.onFailure { error(it) }
    }

    private fun deleteSelectedProfile() {
        val index = profileList.selectedIndex
        if (index < 0) return
        val profile = profileModel.getElementAt(index)
        val answer = JOptionPane.showConfirmDialog(
            this,
            "Удалить профиль «${profile.name}»?",
            "Удалить",
            JOptionPane.YES_NO_OPTION,
        )
        if (answer == JOptionPane.YES_OPTION) {
            store.deleteProfile(index)
            reloadProfileList()
            refresh()
        }
    }

    private fun selectProfile() {
        val index = profileList.selectedIndex
        if (index < 0) return
        store.selectProfile(index)
        reloadProfileList()
        refresh()
        cards.show(content, "connect")
    }

    private fun selectedProfile(): DesktopProfile? =
        profileList.selectedValue

    private fun reloadProfileList() {
        val state = store.snapshot()
        profileModel.clear()
        state.profiles.forEach { profileModel.addElement(it) }
        if (state.activeIndex in state.profiles.indices) {
            profileList.selectedIndex = state.activeIndex
        }
    }

    // ── Журнал ──────────────────────────────────────────────────────────────

    private fun buildLogsPage(): JPanel = JPanel(BorderLayout(0, 12)).apply {
        background = Ui.bg
        border = EmptyBorder(28, 32, 28, 32)
        add(JPanel(BorderLayout()).apply {
            background = Ui.bg
            add(JLabel("Журнал").apply {
                foreground = Ui.text
                font = font.deriveFont(Font.BOLD, 22f)
            }, BorderLayout.WEST)
            add(styledButton("Очистить").apply {
                addActionListener { logArea.text = "" }
            }, BorderLayout.EAST)
        }, BorderLayout.NORTH)
        add(logScroll, BorderLayout.CENTER)
    }

    // ── Настройки ───────────────────────────────────────────────────────────

    private fun buildSettingsPage(): JPanel = JPanel(GridBagLayout()).apply {
        background = Ui.bg
        border = EmptyBorder(28, 32, 28, 32)

        val form = JPanel(GridBagLayout()).apply { background = Ui.surface }
        form.border = EmptyBorder(22, 24, 22, 24)
        val gbc = GridBagConstraints().apply {
            gridx = 0
            gridy = 0
            weightx = 1.0
            fill = GridBagConstraints.HORIZONTAL
            insets = Insets(0, 0, 12, 0)
        }

        form.add(sectionLabel("Подключение"), gbc)
        gbc.gridy++
        form.add(fieldRow("Режим", modeBox), gbc)
        gbc.gridy++
        form.add(fieldRow("MTU", mtuSpinner), gbc)
        gbc.gridy++
        form.add(fieldRow("Тип IP", ipTypeBox), gbc)
        gbc.gridy++
        form.add(fieldRow("Исключённые маршруты (CIDR через запятую)", routesField), gbc)
        gbc.gridy++
        form.add(blockAdsBox, gbc)
        gbc.gridy++
        form.add(JPanel(FlowLayout(FlowLayout.LEFT, 0, 0)).apply {
            background = Ui.surface
            add(styledButton("Сохранить настройки", accent = true).apply {
                addActionListener { saveSettings() }
            })
            add(Box.createHorizontalStrut(10))
            add(killSwitchButton.apply {
                addActionListener { toggleKillSwitch() }
            })
        }, gbc)
        gbc.gridy++
        gbc.weighty = 1.0
        form.add(Box.createVerticalGlue(), gbc)

        add(form, GridBagConstraints().apply {
            gridx = 0
            gridy = 0
            weightx = 1.0
            weighty = 1.0
            fill = GridBagConstraints.BOTH
        })
    }

    private fun sectionLabel(text: String): JLabel = JLabel(text).apply {
        foreground = Ui.muted
        font = font.deriveFont(Font.BOLD, 11f)
    }

    private fun fieldRow(label: String, field: Component): JPanel =
        JPanel(BorderLayout(0, 5)).apply {
            background = Ui.surface
            add(JLabel(label).apply {
                foreground = Ui.muted
                font = font.deriveFont(12f)
            }, BorderLayout.NORTH)
            add(field, BorderLayout.CENTER)
        }

    private fun loadSettingsIntoForm() {
        val state = store.snapshot()
        modeBox.selectedItem = state.mode
        ipTypeBox.selectedItem = state.ipType
        blockAdsBox.isSelected = state.blockAds
        mtuSpinner.value = state.mtu
        routesField.text = state.excludedRoutes
    }

    private fun saveSettings() {
        runCatching {
            store.updateSettings(
                mode = modeBox.selectedItem as ConnectionMode,
                blockAds = blockAdsBox.isSelected,
                mtu = (mtuSpinner.value as Number).toInt(),
                ipType = ipTypeBox.selectedItem as IpType,
                excludedRoutes = routesField.text,
            )
            VpnConnector.refreshFromProfile()
        }.onSuccess {
            appendLog("[info] настройки сохранены")
        }.onFailure { error(it) }
    }

    private fun toggleKillSwitch() {
        Thread {
            runCatching {
                if (killSwitchEnabled) {
                    VpnConnector.stopKillSwitch(DesktopPlatformContext)
                } else {
                    VpnConnector.startKillSwitch(DesktopPlatformContext)
                }
                killSwitchEnabled = !killSwitchEnabled
            }.onFailure { error(it) }
            SwingUtilities.invokeLater {
                killSwitchButton.text =
                    if (killSwitchEnabled) "Выключить Kill Switch" else "Включить Kill Switch"
            }
        }.start()
    }

    // ── действия и обновление ───────────────────────────────────────────────

    private fun toggleConnection() {
        val running = isRunning(VpnConnector.status.value)
        connectButton.isEnabled = false
        Thread {
            runCatching {
                if (running) {
                    VpnConnector.stop(DesktopPlatformContext)
                } else {
                    VpnConnector.start(DesktopPlatformContext)
                }
            }.onFailure { error(it) }
            SwingUtilities.invokeLater { connectButton.isEnabled = true }
        }.apply { isDaemon = true }.start()
    }

    private fun refresh() {
        val status = VpnConnector.status.value
        val running = isRunning(status)
        val (label, color) = when (status) {
            VpnStatus.Stopped -> "Не подключено" to Ui.text
            VpnStatus.Starting -> "Подключение…" to Ui.warning
            VpnStatus.Running -> "Подключено" to Ui.success
            is VpnStatus.Error -> "Ошибка" to Ui.danger
        }
        connectStatus.text = label
        connectStatus.foreground = color
        connectButton.text = if (running) "Отключиться" else "Подключиться"

        statusPill.text = when (status) {
            VpnStatus.Stopped -> "ВЫКЛЮЧЕНО"
            VpnStatus.Starting -> "ПОДКЛЮЧЕНИЕ"
            VpnStatus.Running -> "ПОДКЛЮЧЕНО"
            is VpnStatus.Error -> "ОШИБКА"
        }
        statusPill.foreground = color
        statusPill.background = blend(color, Ui.surfaceAlt)

        val profileName = store.activeProfileName()
        connectProfile.text = profileName?.let { "Профиль: $it" } ?: "Профиль не выбран"
        versionLabel.text = "xray ${VpnConnector.version.value}"

        val since = VpnConnector.connectedSince.value
        val elapsed = if (since != null) formatDuration(max(0L, System.currentTimeMillis() - since)) else "—"
        val mode = VpnConnector.connectionMode()?.let { describeMode(it) } ?: "—"
        details.text = "Режим: $mode    ·    Время: $elapsed"

        val t = VpnConnector.traffic.value
        traffic.text = "↑ ${formatBytes(t.sentBytes)}    ↓ ${formatBytes(t.receivedBytes)}"
        if (status is VpnStatus.Error) {
            connectProfile.text = status.message
            connectProfile.foreground = Ui.danger
        } else {
            connectProfile.foreground = Ui.muted
        }
    }

    private fun isRunning(status: VpnStatus): Boolean =
        status is VpnStatus.Running || status is VpnStatus.Starting

    private fun describeMode(mode: ConnectionMode): String = when (mode) {
        ConnectionMode.TUN -> "TUN"
        ConnectionMode.PROXY -> "Proxy"
        ConnectionMode.TUN_PLUS_PROXY -> "TUN + Proxy"
    }

    private fun shutdown() {
        isEnabled = false
        Thread {
            runCatching { VpnConnector.stop(DesktopPlatformContext) }
            SwingUtilities.invokeLater {
                dispose()
                System.exit(0)
            }
        }.apply { isDaemon = true }.start()
    }

    private fun installLogCapture() {
        val tee = TeeOutputStream(System.out, ::appendLog)
        System.setOut(PrintStream(tee, true))
        val errTee = TeeOutputStream(System.err, ::appendLog)
        System.setErr(PrintStream(errTee, true))
    }

    private fun appendLog(text: String) {
        SwingUtilities.invokeLater {
            logArea.append(text)
            if (!text.endsWith("\n")) logArea.append("\n")
            logArea.caretPosition = logArea.document.length
        }
    }

    private fun error(t: Throwable) {
        appendLog("[error] ${t.message ?: t::class.simpleName}")
        JOptionPane.showMessageDialog(this, t.message ?: t.toString(), "Ошибка", JOptionPane.ERROR_MESSAGE)
    }

    // ── утилиты ─────────────────────────────────────────────────────────────

    private fun styledButton(text: String, accent: Boolean = false): JButton =
        JButton(text).apply {
            isOpaque = true
            isContentAreaFilled = true
            isBorderPainted = false
            isFocusPainted = false
            cursor = Cursor.getPredefinedCursor(Cursor.HAND_CURSOR)
            font = font.deriveFont(Font.BOLD, 13f)
            background = if (accent) Ui.primary else Ui.surfaceAlt
            foreground = if (accent) Color.WHITE else Ui.text
            border = EmptyBorder(9, 14, 9, 14)
        }

    private inner class ProfileRenderer : ListCellRenderer<DesktopProfile> {
        override fun getListCellRendererComponent(
            list: JList<out DesktopProfile>,
            value: DesktopProfile,
            index: Int,
            isSelected: Boolean,
            cellHasFocus: Boolean,
        ): Component {
            val active = index == store.snapshot().activeIndex
            return JPanel(BorderLayout(0, 3)).apply {
                background = when {
                    isSelected -> Ui.surfaceAlt
                    else -> Ui.surface
                }
                border = EmptyBorder(8, 12, 8, 12)
                add(JLabel((if (active) "● " else "") + value.name).apply {
                    foreground = if (active) Ui.primary else Ui.text
                    font = font.deriveFont(Font.BOLD, 13f)
                }, BorderLayout.NORTH)
                add(JLabel(profileSummary(value.json)).apply {
                    foreground = Ui.muted
                    font = font.deriveFont(11f)
                }, BorderLayout.SOUTH)
            }
        }
    }

    private class EnumRenderer<T>(private val label: (T) -> String) : ListCellRenderer<T> {
        override fun getListCellRendererComponent(
            list: JList<out T>,
            value: T,
            index: Int,
            isSelected: Boolean,
            cellHasFocus: Boolean,
        ): Component = JLabel(label(value)).apply {
            foreground = Ui.text
            background = if (isSelected) Ui.surfaceAlt else Ui.surface
            isOpaque = true
            border = EmptyBorder(6, 10, 6, 10)
        }
    }

    private fun blend(color: Color, background: Color): Color = Color(
        (color.red * 0.22 + background.red * 0.78).toInt(),
        (color.green * 0.22 + background.green * 0.78).toInt(),
        (color.blue * 0.22 + background.blue * 0.78).toInt(),
    )

    private fun profileSummary(json: String): String {
        val trimmed = json.replace(Regex("\\s+"), " ").trim()
        return if (trimmed.length > 90) trimmed.take(90) + "…" else trimmed
    }

    private fun formatDuration(ms: Long): String {
        val total = ms / 1000
        val h = total / 3600
        val m = (total % 3600) / 60
        val s = total % 60
        return if (h > 0) "%d:%02d:%02d".format(h, m, s) else "%02d:%02d".format(m, s)
    }

    private fun formatBytes(bytes: Long): String {
        if (bytes < 1024) return "$bytes Б"
        val units = listOf("КБ", "МБ", "ГБ", "ТБ")
        var value = bytes.toDouble() / 1024
        var index = 0
        while (value >= 1024 && index < units.lastIndex) {
            value /= 1024
            index++
        }
        return "%.1f %s".format(value, units[index])
    }

    /** Копирует вывод в консоль и в окно журнала. */
    private class TeeOutputStream(
        private val original: java.io.PrintStream,
        private val sink: (String) -> Unit,
    ) : OutputStream() {
        private val buffer = StringBuilder()

        override fun write(b: Int) {
            synchronized(buffer) {
                if (b == '\n'.code) {
                    sink(buffer.toString())
                    buffer.setLength(0)
                } else {
                    buffer.append(b.toChar())
                }
            }
            original.write(b)
        }
    }
}
