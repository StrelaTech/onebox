package com.strela.sui.design

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsBottomHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.unit.dp
import com.strela.sui.SuiTheme
import androidx.compose.foundation.LocalIndication
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState

/**
 * Нижняя панель навигации: фон тянется под системную панель (инсеты
 * добавляются отдельным спейсером), разделитель сверху и ряд элементов
 * [NavigationBarItem].
 */
@Composable
fun NavigationBar(
    modifier: Modifier = Modifier,
    content: @Composable RowScope.() -> Unit,
) {
    val colors = SuiTheme.colorScheme

    Column(
        modifier = modifier
            .fillMaxWidth()
            .background(colors.background),
    ) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(0.5.dp)
                .background(colors.dividerLine.copy(alpha = 0.6f)),
        )
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .height(58.dp),
            verticalAlignment = Alignment.CenterVertically,
            content = content,
        )
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .windowInsetsBottomHeight(WindowInsets.navigationBars),
        )
    }
}

/**
 * Элемент нижней навигации: иконка + подпись. Выбранная вкладка показывает
 * filled-иконку, не выбранная — outline. Переключение анимировано: цвет,
 * масштаб иконки и мягкая подложка.
 */
@Composable
fun RowScope.NavigationBarItem(
    selected: Boolean,
    onClick: () -> Unit,
    outline: ImageVector,
    filled: ImageVector,
    label: String,
) {
    val colors = SuiTheme.colorScheme
    val tint by animateColorAsState(
        targetValue = if (selected) colors.onBackground else colors.onBackgroundVariant,
        animationSpec = tween(durationMillis = 220),
        label = "SuiNavTint",
    )
    val iconScale by animateFloatAsState(
        targetValue = if (selected) 1f else 0.9f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioMediumBouncy,
            stiffness = Spring.StiffnessMediumLow,
        ),
        label = "SuiNavIconScale",
    )
    val labelAlpha by animateFloatAsState(
        targetValue = if (selected) 1f else 0.72f,
        animationSpec = tween(durationMillis = 200),
        label = "SuiNavLabelAlpha",
    )
    val indicatorAlpha by animateFloatAsState(
        targetValue = if (selected) 1f else 0f,
        animationSpec = tween(durationMillis = 220),
        label = "SuiNavIndicator",
    )

    Column(
        modifier = Modifier
            .weight(1f)
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(
            modifier = Modifier.padding(top = 6.dp),
            contentAlignment = Alignment.Center,
        ) {
            Box(
                modifier = Modifier
                    .width(46.dp)
                    .height(27.dp)
                    .graphicsLayer { alpha = indicatorAlpha }
                    .background(colors.surfaceContainerHigh, RoundedCornerShape(14.dp)),
            )
            AnimatedContent(
                targetState = selected,
                transitionSpec = {
                    fadeIn(tween(durationMillis = 180)) togetherWith
                        fadeOut(tween(durationMillis = 120))
                },
                label = "SuiNavIcon",
            ) { isSelected ->
                Icon(
                    imageVector = if (isSelected) filled else outline,
                    contentDescription = null,
                    modifier = Modifier
                        .size(24.dp)
                        .graphicsLayer {
                            scaleX = iconScale
                            scaleY = iconScale
                        },
                    tint = tint,
                )
            }
        }
        Text(
            text = label,
            style = SuiTheme.textStyles.footnote2,
            color = tint,
            maxLines = 1,
            modifier = Modifier
                .padding(top = 3.dp, bottom = 7.dp)
                .graphicsLayer { alpha = labelAlpha },
        )
    }
}

/**
 * Нижняя навигация в виде плавающего пузырька: не растянута на всю ширину,
 * имеет скруглённые края, обводку, мягкую тень и легко парётся над контентом.
 * Внутри лежат [BubbleNavigationBarItem].
 */
@Composable
fun BubbleNavigationBar(
    modifier: Modifier = Modifier,
    content: @Composable RowScope.() -> Unit,
) {
    val colors = SuiTheme.colorScheme

    Column(
        modifier = modifier
            .fillMaxWidth()
            .padding(horizontal = 18.dp)
            .padding(bottom = 6.dp),
    ) {
        // Тонкий разделитель над пузырьком.
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(0.5.dp)
                .background(colors.dividerLine.copy(alpha = 0.5f)),
        )

        // Парение пузырька вверх-вниз.
        val float by rememberInfiniteTransition(label = "BubbleFloat")
            .animateFloat(
                initialValue = 0f,
                targetValue = 5f,
                animationSpec = infiniteRepeatable(
                    animation = tween(durationMillis = 2800, delayMillis = 150),
                    repeatMode = RepeatMode.Reverse,
                ),
                label = "BubbleFloatY",
            )

        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(70.dp)
                .graphicsLayer { translationY = float },
            contentAlignment = Alignment.BottomCenter,
        ) {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(60.dp)
                    .padding(horizontal = 10.dp)
                    .shadow(elevation = 12.dp, shape = RoundedCornerShape(34.dp))
                    .clip(RoundedCornerShape(34.dp))
                    .background(colors.surfaceContainerHigh)
                    .border(
                        border = BorderStroke(
                            width = 1.dp,
                            color = colors.dividerLine.copy(alpha = 0.4f),
                        ),
                        shape = RoundedCornerShape(34.dp),
                    ),
                shadowElevation = 0.dp,
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    content = content,
                )
            }
        }

        // Место под системную навигацию (жесты).
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .windowInsetsBottomHeight(WindowInsets.navigationBars),
        )
    }
}

/**
 * Элемент пузырьковой навигации: иконка + подпись. При переключении вкладки
 * иконка «прыгает», окрашивается в акцентный цвет, под ней раздувается
 * пузырёк-подложка, подпись масштабируется. При нажатии весь элемент мягко
 * проседает.
 */
@Composable
fun RowScope.BubbleNavigationBarItem(
    selected: Boolean,
    onClick: () -> Unit,
    outline: ImageVector,
    filled: ImageVector,
    label: String,
    index: Int = 0,
    total: Int = 3,
) {
    val colors = SuiTheme.colorScheme
    val interactionSource = remember { MutableInteractionSource() }
    val pressed by interactionSource.collectIsPressedAsState()

    val tint by animateColorAsState(
        targetValue = if (selected) colors.primary else colors.onBackgroundVariant,
        animationSpec = tween(durationMillis = 260),
        label = "BubbleNavTint",
    )
    val iconScale by animateFloatAsState(
        targetValue = if (selected) 1.06f else 0.9f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioMediumBouncy,
            stiffness = Spring.StiffnessMedium,
        ),
        label = "BubbleNavIconScale",
    )
    // Мгновенный «поп» иконки при выборе вкладки.
    val iconPop by animateFloatAsState(
        targetValue = if (selected) 1.2f else 1f,
        animationSpec = tween(durationMillis = 160),
        label = "BubbleNavIconPop",
    )
    val pillAlpha by animateFloatAsState(
        targetValue = if (selected) 1f else 0f,
        animationSpec = tween(durationMillis = 260),
        label = "BubbleNavPillAlpha",
    )
    val pillScale by animateFloatAsState(
        targetValue = if (selected) 1f else 0.75f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioMediumBouncy,
            stiffness = Spring.StiffnessMediumLow,
        ),
        label = "BubbleNavPillScale",
    )
    // Мягкое проседание элемента при нажатии.
    val pressScale by animateFloatAsState(
        targetValue = if (pressed) 0.95f else 1f,
        animationSpec = spring(
            dampingRatio = Spring.DampingRatioNoBouncy,
            stiffness = Spring.StiffnessHigh,
        ),
        label = "BubbleNavPressScale",
    )

    Column(
        modifier = Modifier
            .weight(1f)
            .graphicsLayer { scaleX = pressScale; scaleY = pressScale }
            .clickable(
                interactionSource = interactionSource,
                indication = LocalIndication.current,
                enabled = true,
                onClick = onClick,
            ),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        // Стаaggered-появление элементов при первом запуске.
        AnimatedVisibility(
            visible = true,
            enter = fadeIn(
                animationSpec = tween(
                    durationMillis = 380,
                    delayMillis = (index * 70).coerceAtMost(280),
                ),
            ) + slideInVertically(
                animationSpec = tween(
                    durationMillis = 420,
                    delayMillis = (index * 70).coerceAtMost(280),
                ),
            ) { -8 },
            label = "BubbleNavItemEntrance",
        ) {
            Box(
                modifier = Modifier.padding(top = 5.dp),
                contentAlignment = Alignment.Center,
            ) {
                // Пузырёк-подложка под активной иконкой.
                Box(
                    modifier = Modifier
                        .size(40.dp)
                        .background(
                            if (selected) colors.primaryContainer.copy(alpha = 0.5f)
                            else Color.Transparent,
                        )
                        .clip(CircleShape)
                        .graphicsLayer {
                            alpha = pillAlpha
                            scaleX = pillScale
                            scaleY = pillScale
                        },
                )
                AnimatedContent(
                    targetState = selected,
                    transitionSpec = {
                        (
                            fadeIn(tween(durationMillis = 180)) +
                                scaleIn(
                                    animationSpec = tween(durationMillis = 200),
                                    initialScale = 0.75f,
                                )
                        ) togetherWith fadeOut(tween(durationMillis = 120))
                    },
                    label = "BubbleNavIcon",
                ) { isSelected ->
                    Icon(
                        imageVector = if (isSelected) filled else outline,
                        contentDescription = label,
                        modifier = Modifier
                            .size(24.dp)
                            .graphicsLayer {
                                scaleX = iconScale * iconPop
                                scaleY = iconScale * iconPop
                            },
                        tint = tint,
                    )
                }
            }
        }
    }
}
