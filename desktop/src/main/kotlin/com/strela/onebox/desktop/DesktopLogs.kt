package com.strela.onebox.desktop

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.strela.sui.SuiTheme
import com.strela.sui.design.Button
import com.strela.sui.design.Icon
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.TextField
import com.strela.sui.design.icons.SuiIcons
import com.strela.sui.kit.SectionTitle

/** Экран журнала: поиск, фильтр по уровню, очистка. */
@Composable
fun LogsScreen() {
    val colors = SuiTheme.colorScheme
    val all = DesktopLog.lines
    var search by remember { mutableStateOf("") }
    var level by remember { mutableStateOf("all") }
    val listState = rememberLazyListState()

    val lines = remember(all.toList(), search, level) {
        all.filter { line ->
            val levelMatches = when (level) {
                "error" -> line.contains("[error]", ignoreCase = true)
                "warn" -> line.contains("[warn]", ignoreCase = true)
                "info" -> line.contains("[info]", ignoreCase = true)
                else -> true
            }
            val searchMatches = search.isBlank() || line.contains(search, ignoreCase = true)
            levelMatches && searchMatches
        }
    }

    LaunchedEffect(lines.size) {
        if (lines.isNotEmpty()) listState.scrollToItem(lines.lastIndex)
    }

    Column(Modifier.fillMaxSize().padding(24.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            SectionTitle(text = "Журнал", icon = SuiIcons.Terminal, modifier = Modifier.weight(1f))
            Button(onClick = { DesktopLog.clear() }) {
                Icon(SuiIcons.Trash, null, Modifier.size(17.dp))
                Text("Очистить", style = SuiTheme.textStyles.button, modifier = Modifier.padding(start = 6.dp))
            }
        }
        Spacer(Modifier.height(12.dp))

        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            TextField(
                value = search,
                onValueChange = { search = it },
                modifier = Modifier.weight(1f),
                placeholder = "Поиск по журналу",
                leadingIcon = {
                    Icon(SuiIcons.Search, null, Modifier.size(17.dp), tint = colors.onSurfaceContainerVariant)
                },
            )
            Spacer(Modifier.width(4.dp))
            listOf(
                "all" to "Все",
                "info" to "Info",
                "warn" to "Warn",
                "error" to "Error",
            ).forEach { (key, label) ->
                val selected = level == key
                Surface(
                    onClick = { level = key },
                    shape = RoundedCornerShape(10.dp),
                    color = if (selected) colors.primaryContainer else colors.surfaceContainer,
                ) {
                    Text(
                        text = label,
                        style = SuiTheme.textStyles.footnote2,
                        color = if (selected) colors.onPrimaryContainer else colors.onSurfaceContainerVariant,
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                    )
                }
            }
        }

        Spacer(Modifier.height(12.dp))
        Surface(
            modifier = Modifier.fillMaxSize(),
            shape = RoundedCornerShape(16.dp),
            color = colors.surfaceContainer,
        ) {
            if (lines.isEmpty()) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text(
                        text = if (all.isEmpty()) "Журнал пуст" else "Ничего не найдено",
                        style = SuiTheme.textStyles.body2,
                        color = colors.onSurfaceContainerVariant,
                    )
                }
            } else {
                LazyColumn(
                    state = listState,
                    modifier = Modifier.fillMaxSize().padding(horizontal = 16.dp, vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(2.dp),
                ) {
                    itemsIndexed(lines) { _, line ->
                        Text(
                            text = line,
                            style = SuiTheme.textStyles.footnote2,
                            color = when {
                                line.contains("[error]", ignoreCase = true) -> colors.error
                                line.contains("[warn]", ignoreCase = true) -> colors.warning
                                else -> colors.onSurfaceContainer
                            },
                        )
                    }
                }
            }
        }
    }
}
