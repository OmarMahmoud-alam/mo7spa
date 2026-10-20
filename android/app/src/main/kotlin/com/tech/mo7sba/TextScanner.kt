package com.tech.mo7sba

import android.app.Activity
import android.net.Uri
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * On-device OCR (ML Kit bundled Latin model; no network, no Play-services
 * download). Never logs the recognised text.
 */
class TextScanner(private val activity: Activity) {
    private val executor = Executors.newSingleThreadExecutor()

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, "mo7spa/text_scan").setMethodCallHandler { call, result ->
            if (call.method != "recognize" && call.method != "barcodes") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            if (path == null) {
                result.error("bad_args", "path is required", null)
                return@setMethodCallHandler
            }
            if (call.method == "barcodes") {
                executor.execute { scanBarcodes(path, result) }
                return@setMethodCallHandler
            }
            executor.execute {
                try {
                    val image = InputImage.fromFilePath(activity, Uri.fromFile(File(path)))
                    val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                    recognizer.process(image)
                        .addOnSuccessListener { text ->
                            recognizer.close()
                            val out = ArrayList<Map<String, Any>>()
                            for (block in text.textBlocks) {
                                for (line in block.lines) {
                                    val box = line.boundingBox ?: continue
                                    out.add(
                                        mapOf(
                                            "text" to line.text,
                                            "l" to box.left,
                                            "t" to box.top,
                                            "r" to box.right,
                                            "b" to box.bottom,
                                        ),
                                    )
                                }
                            }
                            result.success(out)
                        }
                        .addOnFailureListener {
                            recognizer.close()
                            result.error("ocr_failed", "recognition failed", null)
                        }
                } catch (e: Exception) {
                    activity.runOnUiThread { result.error("ocr_failed", "recognition failed", null) }
                }
            }
        }
    }

    /** On-device QR / 2D code detection (bundled model). Never logs payloads. */
    private fun scanBarcodes(path: String, result: MethodChannel.Result) {
        try {
            val image = InputImage.fromFilePath(activity, Uri.fromFile(File(path)))
            val options = BarcodeScannerOptions.Builder()
                .setBarcodeFormats(
                    Barcode.FORMAT_QR_CODE,
                    Barcode.FORMAT_DATA_MATRIX,
                    Barcode.FORMAT_AZTEC,
                    Barcode.FORMAT_PDF417,
                )
                .build()
            val scanner = BarcodeScanning.getClient(options)
            scanner.process(image)
                .addOnSuccessListener { codes ->
                    scanner.close()
                    result.success(codes.mapNotNull { it.rawValue })
                }
                .addOnFailureListener {
                    scanner.close()
                    result.error("barcode_failed", "scan failed", null)
                }
        } catch (e: Exception) {
            activity.runOnUiThread { result.error("barcode_failed", "scan failed", null) }
        }
    }
}
