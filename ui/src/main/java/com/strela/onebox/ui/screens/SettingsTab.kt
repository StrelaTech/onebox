package com.strela.onebox.ui.screens

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import com.strela.onebox.ui.SettingsScreen

/**
 * Вкладка «Настройки»: хаб из секций — внешний вид, подключение, расширенные,
 * подписки, диагностика, о приложении. Каждый раздел открывает свой экран (App.kt).
 */
@Composable
fun SettingsTab(
    context: Context,
    onOpenAppearance: () -> Unit,
    onOpenConnection: () -> Unit,
    onOpenAdvanced: () -> Unit,
    onOpenSubscriptions: () -> Unit,
    onOpenDiagnostics: () -> Unit,
    onOpenAbout: () -> Unit,
    modifier: Modifier = Modifier,
) {
    SettingsScreen(
        onOpenAppearance = onOpenAppearance,
        onOpenConnection = onOpenConnection,
        onOpenAdvanced = onOpenAdvanced,
        onOpenSubscriptions = onOpenSubscriptions,
        onOpenDiagnostics = onOpenDiagnostics,
        onOpenAbout = onOpenAbout,
        modifier = modifier,
    )
}
