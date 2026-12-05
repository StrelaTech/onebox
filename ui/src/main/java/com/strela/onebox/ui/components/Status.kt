package com.strela.onebox.ui.components

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.dp
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.api.VpnStatus
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.onebox.ui.strings

/**
 * Визуальное состояние VPN: цвет и тексты для пилюли в шапке и карточки подключения.
 * Общие для :ui компоненты — экраны не должны дублировать маппинг статуса.
 */

private val RunningColor = Color(0xFF34C759)
private val StartingColor = Color(0xFFFF9F0A)

fun statusColor(status: VpnStatus): Color = when (status) {
    is VpnStatus.Stopped -> Color(0xFF8E8E93)
    is VpnStatus.Starting -> StartingColor
    is VpnStatus.Running -> RunningColor
    is VpnStatus.Error -> Color(0xFFFF3B30)
}

/** Короткая метка статуса для пилюли в шапке. */
@Composable
fun statusShort(status: VpnStatus): String = when (status) {
    is VpnStatus.Stopped -> strings.statusStoppedShort
    is VpnStatus.Starting -> strings.statusStartingShort
    is VpnStatus.Running -> strings.statusRunningShort
    is VpnStatus.Error -> strings.statusErrorShort
}

/** Полный заголовок статуса для карточки подключения. */
@Composable
fun statusTitle(status: VpnStatus): String = when (status) {
    is VpnStatus.Stopped -> strings.statusStoppedTitle
    is VpnStatus.Starting -> strings.statusStartingTitle
    is VpnStatus.Running -> strings.statusRunningTitle
    is VpnStatus.Error -> strings.statusErrorTitle
}

/** Описание статуса для карточки подключения. */
@Composable
fun statusDescription(status: VpnStatus): String = when (status) {
    is VpnStatus.Stopped -> strings.statusStoppedDescription
    is VpnStatus.Starting -> strings.statusStartingDescription
    is VpnStatus.Running -> strings.statusRunningDescription
    is VpnStatus.Error -> "Проверьте конфиг и посмотрите логи"
}

/** Мини-пилюля с индикатором и подписью состояния VPN — в шапке приложения. */
@Composable
fun StatusPill(status: VpnStatus, modifier: Modifier = Modifier) {
    // Плавная смена цвета статуса и «дыхание» точки, пока туннель активен.
    val color by animateColorAsState(
        targetValue = statusColor(status),
        animationSpec = tween(durationMillis = 320),
        label = "StatusPillColor",
    )
    val pulse = rememberInfiniteTransition(label = "StatusPillPulse")
    val pulseAlpha by pulse.animateFloat(
        initialValue = 0.4f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(durationMillis = 850),
            repeatMode = RepeatMode.Reverse,
        ),
        label = "StatusPillPulseAlpha",
    )
    val animatedDotAlpha = when (status) {
        is VpnStatus.Running, is VpnStatus.Starting -> pulseAlpha
        else -> 1f
    }
    val shortStatus = statusShort(status)

    Surface(
        modifier = modifier,
        shape = CircleShape,
        color = color.copy(alpha = 0.14f),
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 9.dp, vertical = 5.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(5.dp),
        ) {
            Surface(
                modifier = Modifier
                    .size(6.dp)
                    .graphicsLayer { alpha = animatedDotAlpha },
                shape = CircleShape,
                color = color,
            ) {}
            AnimatedContent(
                targetState = shortStatus,
                transitionSpec = {
                    fadeIn(tween(durationMillis = 180)) togetherWith
                        fadeOut(tween(durationMillis = 120))
                },
                label = "StatusPillText",
            ) { text ->
                Text(
                    text = text,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = color,
                )
            }
        }
    }
}
