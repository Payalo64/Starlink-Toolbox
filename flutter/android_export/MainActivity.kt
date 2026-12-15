package ua.payalnik.starlink_toolbox

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream

class MainActivity : FlutterActivity() {
    private data class Pending(val format: String, val text: String, val result: MethodChannel.Result)
    private var pending: Pending? = null
    private val requestCode = 7301
    private val mime = mapOf("json" to "application/json", "txt" to "text/plain",
        "csv" to "text/csv", "pdf" to "application/pdf")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ua.payalnik.toolbox/export")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveReport") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val format = call.argument<String>("format")
                val text = call.argument<String>("text")
                val name = call.argument<String>("name") ?: "starlink-toolbox-report"
                val safeName = if (name in setOf("starlink-toolbox-report", "starlink-maintenance")) name else "starlink-toolbox-report"
                if (format == null || format !in mime || text == null ||
                    text.toByteArray(Charsets.UTF_8).size > 32768) {
                    result.error("invalid", "Invalid export payload", null)
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    result.error("busy", "Another export is active", null)
                    return@setMethodCallHandler
                }
                pending = Pending(format, text, result)
                try {
                    startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = mime.getValue(format)
                        putExtra(Intent.EXTRA_TITLE, "$safeName.$format")
                    }, requestCode)
                } catch (_: Exception) {
                    pending = null
                    result.error("picker", "Cannot open document picker", null)
                }
            }
    }

    @Deprecated("Android activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != this.requestCode) return
        val job = pending ?: return
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            pending = null
            job.result.success(false)
            return
        }
        val uri = data.data!!
        Thread {
            var ok = false
            try {
                val output = contentResolver.openOutputStream(uri, "w")
                    ?: throw IllegalStateException("Cannot open document")
                output.use { stream ->
                    if (job.format == "pdf") writePdf(job.text, stream)
                    else stream.write(job.text.toByteArray(Charsets.UTF_8))
                }
                ok = true
            } catch (_: Exception) {
                // Do not log source values or provider URI.
            }
            runOnUiThread {
                pending = null
                if (ok) job.result.success(true)
                else job.result.error("write", "Cannot save document", null)
            }
        }.start()
    }

    private fun writePdf(text: String, output: OutputStream) {
        val pdf = PdfDocument()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(20, 32, 48)
            textSize = 12f
            typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        }
        var pageNumber = 1
        var page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber).create())
        var y = 52f
        try {
            fun draw(line: String) {
                if (y > 790f) {
                    pdf.finishPage(page)
                    pageNumber++
                    page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, pageNumber).create())
                    y = 52f
                }
                page.canvas.drawText(line, 42f, y, paint)
                y += 19f
            }
            for (raw in text.split('\n')) {
                var line = raw.trimEnd('\r')
                if (line.isEmpty()) draw("")
                while (line.isNotEmpty()) {
                    val count = paint.breakText(line, true, 511f, null).coerceAtLeast(1)
                    draw(line.substring(0, count))
                    line = line.substring(count)
                }
            }
            pdf.finishPage(page)
            pdf.writeTo(output)
        } finally {
            pdf.close()
        }
    }
}
