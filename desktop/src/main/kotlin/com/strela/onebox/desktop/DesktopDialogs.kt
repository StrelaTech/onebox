package com.strela.onebox.desktop

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.CircularProgressIndicator
import com.strela.sui.design.Icon
import com.strela.sui.design.SuiDialog
import com.strela.sui.design.Text
import com.strela.sui.design.TextField
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.InlineMessage
import javax.swing.JFileChooser
import javax.swing.filechooser.FileNameExtensionFilter
import kotlinx.coroutines.launch

/**
 * Диалог «Добавить»: одна строка ввода для ссылки https://, URI сервера
 * (vless/vmess/trojan/ss/socks/hy2), JSON-конфига xray или base64-подписки.
 */
@Composable
fun ImportDialog(
    onDismiss: () -> Unit,
    onImport: suspend (String) -> ImportOutcome,
    onImported: () -> Unit,
) {
    val colors = SuiTheme.colorScheme
    val scope = rememberCoroutineScope()
    var text by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var result by remember { mutableStateOf<ImportOutcome?>(null) }

    SuiDialog(
        title = "Добавить подписку или сервер",
        onDismissRequest = { if (!busy) onDismiss() },
        modifier = Modifier.width(680.dp),
    ) {
        Text(
            text = "Вставьте ссылку подписки (https://), ссылку сервера (vless://, vmess://, trojan://, ss://, socks://, hy2://), JSON-конфиг xray-core или base64-подписку. Формат определится автоматически.",
            style = SuiTheme.textStyles.body2,
            color = colors.onSurfaceContainerVariant,
        )
        Spacer(Modifier.height(12.dp))
        TextField(
            value = text,
            onValueChange = { text = it; result = null },
            modifier = Modifier.fillMaxWidth().height(200.dp),
            placeholder = "https://example.com/subscription\nили\nvless://uuid@host:443?type=ws&security=tls#Сервер",
            maxLines = 10,
        )

        result?.let { outcome ->
            Spacer(Modifier.height(10.dp))
            when (outcome) {
                is ImportOutcome.Success -> InlineMessage(
                    text = outcome.message,
                    icon = SuiIcons.Check,
                    color = colors.primary,
                )
                is ImportOutcome.Failure -> InlineMessage(
                    text = outcome.message,
                    icon = SuiIcons.Alert,
                    color = colors.error,
                )
            }
        }

        Spacer(Modifier.height(14.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Button(onClick = {
                val chooser = JFileChooser().apply {
                    fileFilter = FileNameExtensionFilter("Текст или JSON", "txt", "json", "conf")
                }
                if (chooser.showOpenDialog(null) == JFileChooser.APPROVE_OPTION) {
                    runCatching {
                        text = java.nio.file.Files.readString(chooser.selectedFile.toPath())
                        result = null
                    }
                }
            }, enabled = !busy) {
                Icon(SuiIcons.Upload, null, Modifier.size(17.dp))
                Text("Из файла", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
            Spacer(Modifier.weight(1f))
            Button(onClick = onDismiss, enabled = !busy) {
                Text("Закрыть", style = SuiTheme.textStyles.button)
            }
            Button(
                onClick = {
                    if (busy || text.isBlank()) return@Button
                    busy = true
                    scope.launch {
                        val outcome = try {
                            onImport(text)
                        } catch (error: Exception) {
                            ImportOutcome.Failure(error.message ?: "Ошибка импорта")
                        }
                        result = outcome
                        busy = false
                        if (outcome is ImportOutcome.Success) onImported()
                    }
                },
                enabled = !busy && text.isNotBlank(),
            ) {
                if (busy) {
                    CircularProgressIndicator(modifier = Modifier.size(17.dp))
                    Text("Импорт…", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 8.dp))
                } else {
                    Icon(SuiIcons.Download, null, Modifier.size(17.dp))
                    Text("Импортировать", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
                }
            }
        }
    }
}

/** Простой диалог подтверждения. */
@Composable
fun ConfirmDialog(
    title: String,
    message: String,
    confirmLabel: String = "Удалить",
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
) {
    val colors = SuiTheme.colorScheme
    SuiDialog(title = title, onDismissRequest = onDismiss, modifier = Modifier.width(460.dp)) {
        Text(
            text = message,
            style = SuiTheme.textStyles.body1,
            color = colors.onSurfaceContainerVariant,
        )
        Spacer(Modifier.height(18.dp))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Spacer(Modifier.weight(1f))
            Button(onClick = onDismiss) {
                Text("Отмена", style = SuiTheme.textStyles.button)
            }
            Button(onClick = { onConfirm(); onDismiss() }) {
                Icon(SuiIcons.Trash, null, Modifier.size(17.dp))
                Text(confirmLabel, style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
        }
    }
}
