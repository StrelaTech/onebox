package com.strela.sui.kit

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.roundToIntRect
import androidx.compose.ui.window.Popup
import androidx.compose.ui.window.PopupPositionProvider
import com.strela.sui.SuiTheme
import com.strela.sui.design.Icon
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons

/**
 * Строка с выпадающим меню: нажатие открывает всплывающий список вариантов.
 * Справа — текущее выбранное значение и стрелка раскрытия.
 */
@Composable
fun DropdownRow(
    icon: ImageVector,
    title: String,
    selectedLabel: String,
    options: List<Pair<String, () -> Unit>>,
    modifier: Modifier = Modifier,
    subtitle: String? = null,
) {
    val colors = SuiTheme.colorScheme
    var expanded by remember { mutableStateOf(false) }
    var rowBounds by remember { mutableStateOf(IntRect.Zero) }
    val density = LocalDensity.current
    val gapPx = with(density) { 4.dp.roundToPx() }
    val marginPx = with(density) { 8.dp.roundToPx() }
    val maxWidthPx = with(density) { 340.dp.roundToPx() }
    val positionProvider = remember(rowBounds, gapPx, marginPx, maxWidthPx) {
        object : PopupPositionProvider {
            override fun calculatePosition(
                anchorBounds: IntRect,
                windowSize: IntSize,
                layoutDirection: LayoutDirection,
                popupContentSize: IntSize,
            ): IntOffset {
                val width = popupContentSize.width.coerceAtMost(maxWidthPx)
                val maxX = (windowSize.width - width - marginPx).coerceAtLeast(marginPx)
                val x = rowBounds.left.coerceIn(marginPx, maxX)
                val below = rowBounds.bottom + gapPx
                val y = if (below + popupContentSize.height <= windowSize.height - marginPx) {
                    below
                } else {
                    (rowBounds.top - popupContentSize.height - gapPx).coerceAtLeast(marginPx)
                }
                return IntOffset(x, y)
            }
        }
    }

    Row(
        modifier = modifier
            .fillMaxWidth()
            .onGloballyPositioned { rowBounds = it.boundsInWindow().roundToIntRect() }
            .clickable { expanded = true }
            .padding(horizontal = 18.dp, vertical = 14.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        IconTile(
            icon = icon,
            tint = colors.primary,
            background = colors.primaryContainer,
            size = 38.dp,
            iconSize = 19.dp,
            corner = 12.dp,
        )
        Column(
            modifier = Modifier
                .weight(1f)
                .padding(start = 14.dp, end = 12.dp),
        ) {
            Text(
                text = title,
                style = SuiTheme.textStyles.headline2,
                color = colors.onSurfaceContainer,
            )
            if (!subtitle.isNullOrBlank()) {
                Text(
                    text = subtitle,
                    style = SuiTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                    modifier = Modifier.padding(top = 2.dp),
                )
            }
        }
        Text(
            text = selectedLabel,
            style = SuiTheme.textStyles.footnote2,
            color = colors.onSurfaceContainerVariant,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Icon(
            imageVector = if (expanded) SuiIcons.ArrowUp else SuiIcons.ArrowDown,
            contentDescription = null,
            modifier = Modifier
                .padding(start = 6.dp)
                .size(18.dp),
            tint = colors.onSurfaceContainerVariant,
        )

        if (expanded) {
            Popup(
                popupPositionProvider = positionProvider,
                onDismissRequest = { expanded = false },
            ) {
                Surface(
                    modifier = Modifier.widthIn(max = 340.dp),
                    shape = RoundedCornerShape(16.dp),
                    color = colors.surfaceContainerHigh,
                    shadowElevation = 12.dp,
                ) {
                    Column(modifier = Modifier.padding(8.dp)) {
                        options.forEach { (label, onSelect) ->
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable {
                                        expanded = false
                                        onSelect()
                                    }
                                    .padding(horizontal = 18.dp, vertical = 13.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text(
                                    text = label,
                                    style = SuiTheme.textStyles.body2,
                                    color = colors.onSurfaceContainer,
                                    modifier = Modifier.weight(1f),
                                    maxLines = 1,
                                )
                                if (label == selectedLabel) {
                                    Icon(
                                        imageVector = SuiIcons.Check,
                                        contentDescription = null,
                                        modifier = Modifier.size(18.dp),
                                        tint = colors.primary,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
