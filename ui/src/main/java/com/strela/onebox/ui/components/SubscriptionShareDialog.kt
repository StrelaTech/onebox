package com.strela.onebox.ui.components

import android.graphics.Bitmap
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import com.google.zxing.BarcodeFormat
import com.google.zxing.EncodeHintType
import com.google.zxing.qrcode.QRCodeWriter
import com.journeyapps.barcodescanner.ScanContract
import com.journeyapps.barcodescanner.ScanOptions
import com.strela.onebox.api.VpnConnector
import com.strela.onebox.log.AppLog
import com.strela.onebox.subscription.HttpSubscriptionFetcher
import com.strela.onebox.subscription.ImportSharedSubscriptionsUseCase
import com.strela.onebox.subscription.StoreSubscriptionRepository
import com.strela.onebox.subscription.Subscription
import com.strela.onebox.subscription.SubscriptionShareCodec
import com.strela.onebox.ui.OneBoxTheme
import com.strela.onebox.ui.scanner.SquareCaptureActivity
import com.strela.onebox.ui.strings
import com.strela.sui.design.Button
import com.strela.sui.design.Icon
import com.strela.sui.design.InfiniteProgressIndicator
import com.strela.sui.design.SuiDialog
import com.strela.sui.design.Surface
import com.strela.sui.design.Text
import com.strela.sui.design.icons.SuiIcons
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch

/**
 * Диалог «Поделиться»: QR-код со всеми подписками (URL — ссылкой,
 * ручные серверы — исходными конфигами) и кнопка сканирования такого же
 * кода с другого устройства.
 */
@Composable
fun SubscriptionShareDialog(
    subscriptions: List<Subscription>,
    onDismiss: () -> Unit,
) {
    val s = strings
    val colors = OneBoxTheme.colorScheme
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    val repository = remember(context) { StoreSubscriptionRepository(context) }
    val importShared = remember(repository) {
        ImportSharedSubscriptionsUseCase(HttpSubscriptionFetcher(), repository)
    }

    var loading by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    var messageIsError by remember { mutableStateOf(false) }

    val hasData = remember(subscriptions) {
        subscriptions.any { subscription ->
            !subscription.url.isNullOrBlank() ||
                subscription.servers.isNotEmpty() ||
                !subscription.json.isNullOrBlank()
        }
    }
    val payload = remember(subscriptions, hasData) {
        if (!hasData) null else SubscriptionShareCodec.encode(subscriptions)
    }
    val qrBitmap = remember(payload) { payload?.let { generateQrBitmap(it, 720) } }

    val qrLauncher = rememberLauncherForActivityResult(ScanContract()) { result ->
        val contents = result.contents?.trim().orEmpty()
        if (contents.isEmpty()) {
            AppLog.i("Обмен подписками: QR-код не распознан")
            message = s.shareImportFailed
            messageIsError = true
            return@rememberLauncherForActivityResult
        }
        AppLog.i("Обмен подписками: QR-код распознан (${contents.length} символов)")
        scope.launch {
            loading = true
            message = null
            val imported = try {
                importShared(contents)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                AppLog.e("Обмен подписками: ошибка импорта", e)
                null
            }
            loading = false
            if (imported != null && imported.recognized) {
                // Обновлённые подписки могли затронуть активный профиль.
                VpnConnector.refreshFromProfile()
            }
            messageIsError = imported == null || !imported.recognized || imported.failed > 0
            message = when {
                imported == null || !imported.recognized -> s.shareImportFailed
                imported.subscriptionsAdded == 0 &&
                    imported.serversAdded == 0 &&
                    imported.failed == 0 -> s.shareNothingNew
                imported.failed > 0 -> s.shareImportPartial(
                    imported.subscriptionsAdded,
                    imported.serversAdded,
                    imported.failed,
                )
                else -> s.shareImported(imported.subscriptionsAdded, imported.serversAdded)
            }
        }
    }

    SuiDialog(
        title = s.shareDialogTitle,
        onDismissRequest = {
            if (!loading) {
                AppLog.i("Обмен подписками: диалог закрыт")
                onDismiss()
            }
        },
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            when {
                !hasData -> Text(
                    text = s.shareEmpty,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )

                qrBitmap != null -> {
                    // Белая подложка: тёмная тема не должна мешать сканеру.
                    Surface(
                        modifier = Modifier,
                        shape = RoundedCornerShape(16.dp),
                        color = Color.White,
                    ) {
                        Image(
                            bitmap = qrBitmap.asImageBitmap(),
                            contentDescription = s.shareDialogTitle,
                            modifier = Modifier
                                .padding(10.dp)
                                .size(240.dp),
                        )
                    }
                    Text(
                        text = s.shareQrHint,
                        style = OneBoxTheme.textStyles.footnote2,
                        color = colors.onSurfaceContainerVariant,
                    )
                }

                else -> Text(
                    text = s.shareQrTooLarge,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.error,
                )
            }

            Button(
                onClick = {
                    AppLog.i("Обмен подписками: запуск сканера QR-кодов")
                    qrLauncher.launch(
                        ScanOptions().apply {
                            setDesiredBarcodeFormats(ScanOptions.QR_CODE)
                            setPrompt(s.shareScanPrompt)
                            setBeepEnabled(false)
                            setOrientationLocked(false)
                            setCaptureActivity(SquareCaptureActivity::class.java)
                        }
                    )
                },
                modifier = Modifier.fillMaxWidth(),
                enabled = !loading,
            ) {
                Icon(
                    imageVector = SuiIcons.Camera,
                    contentDescription = null,
                    modifier = Modifier.size(18.dp),
                )
                Text(
                    text = s.shareScanAction,
                    modifier = Modifier.padding(start = 8.dp),
                    style = OneBoxTheme.textStyles.button,
                )
            }

            if (loading) {
                InfiniteProgressIndicator(
                    modifier = Modifier.fillMaxWidth(),
                    color = colors.primary,
                )
                Text(
                    text = s.shareImporting,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = colors.onSurfaceContainerVariant,
                )
            }

            message?.let { text ->
                Text(
                    text = text,
                    style = OneBoxTheme.textStyles.footnote2,
                    color = if (messageIsError) colors.error else colors.primary,
                )
            }

            Spacer(Modifier.height(2.dp))
        }
    }
}

/** Рисует QR-код в Bitmap; null — если данные не помещаются в код. */
private fun generateQrBitmap(content: String, size: Int): Bitmap? = try {
    val matrix = QRCodeWriter().encode(
        content,
        BarcodeFormat.QR_CODE,
        size,
        size,
        mapOf(
            EncodeHintType.MARGIN to 1,
            EncodeHintType.CHARACTER_SET to "UTF-8",
        ),
    )
    val pixels = IntArray(size * size)
    for (y in 0 until size) {
        val offset = y * size
        for (x in 0 until size) {
            pixels[offset + x] = if (matrix.get(x, y)) {
                0xFF000000.toInt()
            } else {
                0xFFFFFFFF.toInt()
            }
        }
    }
    Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888).apply {
        setPixels(pixels, 0, size, 0, 0, size, size)
    }
} catch (e: Exception) {
    AppLog.w("Обмен подписками: не удалось построить QR-код", e)
    null
}
