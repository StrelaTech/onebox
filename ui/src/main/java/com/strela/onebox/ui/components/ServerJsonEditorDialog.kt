package com.strela.onebox.ui.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.strela.onebox.subscription.Server
import com.strela.onebox.subscription.ServerJsonCodec
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.strings
import com.strela.sui.design.Button
import com.strela.sui.design.SuiDialog
import com.strela.sui.design.Text
import com.strela.sui.design.TextField

/**
 * Редактор JSON-конфига одного сервера. Для серверов из xray-конфигов
 * показывает исходный конфиг целиком, для остальных — плоский JSON сервера.
 */
@Composable
fun ServerJsonEditorDialog(
    server: Server,
    onDismiss: () -> Unit,
    onSave: (Server) -> Unit,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme
    var text by remember(server.id, server.json) {
        mutableStateOf(ServerJsonCodec.toEditableJson(server))
    }
    var invalid by remember(server.id) { mutableStateOf(false) }

    SuiDialog(
        title = s.serverJsonTitle(server.nameWithoutFlag.ifBlank { server.endpoint }),
        onDismissRequest = onDismiss,
    ) {
        Column(modifier = Modifier.fillMaxWidth()) {
            Text(
                text = s.serverJsonHint,
                style = OneBoxTheme.textStyles.footnote2,
                color = colors.onSurfaceContainerVariant,
            )
            Spacer(Modifier.height(10.dp))
            TextField(
                value = text,
                onValueChange = {
                    text = it
                    invalid = false
                },
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 200.dp, max = 360.dp),
                maxLines = 20,
            )
            if (invalid) {
                Text(
                    text = s.serverJsonInvalid,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.error,
                    modifier = Modifier.padding(top = 8.dp),
                )
            }
            Spacer(Modifier.height(16.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Button(
                    onClick = onDismiss,
                    modifier = Modifier.weight(1f),
                ) {
                    Text(
                        text = s.close,
                        style = OneBoxTheme.textStyles.button,
                    )
                }
                Button(
                    onClick = {
                        val updated = ServerJsonCodec.parseEdited(text, server)
                        if (updated == null) {
                            invalid = true
                        } else {
                            onSave(updated)
                        }
                    },
                    modifier = Modifier.weight(1f),
                    enabled = text.isNotBlank(),
                ) {
                    Text(
                        text = s.saveAction,
                        style = OneBoxTheme.textStyles.button,
                    )
                }
            }
        }
    }
}
