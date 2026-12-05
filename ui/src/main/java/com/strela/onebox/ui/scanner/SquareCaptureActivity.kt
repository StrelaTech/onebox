package com.strela.onebox.ui.scanner

import com.journeyapps.barcodescanner.CaptureActivity
import com.journeyapps.barcodescanner.DecoratedBarcodeView
import com.strela.onebox.ui.R

/** CaptureActivity с квадратной рамкой сканирования. */
class SquareCaptureActivity : CaptureActivity() {

    override fun initializeContent(): DecoratedBarcodeView {
        setContentView(R.layout.onebox_qr_capture)
        return findViewById(R.id.zxing_barcode_scanner)
    }
}
