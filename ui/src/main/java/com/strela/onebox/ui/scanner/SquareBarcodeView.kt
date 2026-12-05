package com.strela.onebox.ui.scanner

import android.content.Context
import android.graphics.Rect
import android.util.AttributeSet
import com.journeyapps.barcodescanner.BarcodeView

/**
 * BarcodeView с квадратной областью сканирования: рамка всегда квадрат,
 * вписанный в видимую часть превью с отступом по меньшей стороне.
 */
class SquareBarcodeView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : BarcodeView(context, attrs, defStyleAttr) {

    override fun calculateFramingRect(container: Rect, surface: Rect): Rect {
        val intersection = Rect(container)
        if (!intersection.intersect(surface)) {
            return super.calculateFramingRect(container, surface)
        }

        val margin = (minOf(intersection.width(), intersection.height()) * MARGIN_FRACTION).toInt()
        val side = minOf(intersection.width(), intersection.height()) - margin * 2
        if (side <= 0) {
            return super.calculateFramingRect(container, surface)
        }

        val left = intersection.left + (intersection.width() - side) / 2
        val top = intersection.top + (intersection.height() - side) / 2
        return Rect(left, top, left + side, top + side)
    }

    private companion object {
        const val MARGIN_FRACTION = 0.1f
    }
}
