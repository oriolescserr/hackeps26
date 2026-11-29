package cat.rodi.rodi_vision

import android.graphics.Bitmap
import android.graphics.ImageFormat
import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.Build

/**
 * Fotogrames amb MediaCodec, per quan MediaMetadataRetriever no en sap treure: en
 * alguns mòbils (Samsung amb Exynos, HEVC de 10 bits) només torna el primer, perquè
 * s'espera només un segon el descodificador.
 */
class DescodificadorVideo(cami: String) {
    private val extractor = MediaExtractor()
    private val codec: MediaCodec
    private val durada: Long
    private var format: MediaFormat

    /** L'instant de l'últim fotograma que ha sortit; null si cal tornar a buscar. */
    private var ultim: Long? = null
    private var entradaAcabada = false

    init {
        extractor.setDataSource(cami)
        val pista = (0 until extractor.trackCount).first {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)!!.startsWith("video/")
        }
        extractor.selectTrack(pista)
        format = extractor.getTrackFormat(pista)
        durada = format.getLong(MediaFormat.KEY_DURATION)
        format.setInteger(
            MediaFormat.KEY_COLOR_FORMAT,
            MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
        )
        codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        codec.configure(format, null, null, 0)
        codec.start()
    }

    /** El primer fotograma a partir de l'instant, sense girar. */
    fun fotograma(microsegons: Long): Bitmap? {
        // Una mica abans del final, perquè sempre n'hi hagi un.
        val objectiu = microsegons.coerceAtMost(durada - 100_000).coerceAtLeast(0)
        val abans = ultim
        // Si és una mica més endavant, es continua descodificant des d'on s'era.
        if (abans == null || objectiu <= abans || objectiu - abans > 1_500_000) {
            extractor.seekTo(objectiu, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            codec.flush()
            entradaAcabada = false
        }
        ultim = null
        val info = MediaCodec.BufferInfo()
        var senseSortida = 0
        // Fins a 10 s sense que surti res abans de donar-ho per perdut.
        while (senseSortida < 1000) {
            alimenta()
            val i = codec.dequeueOutputBuffer(info, 10_000)
            if (i == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) format = codec.outputFormat
            if (i < 0) {
                senseSortida++
                continue
            }
            senseSortida = 0
            val final = info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0
            if (info.size > 0 && (info.presentationTimeUs >= objectiu || final)) {
                val bitmap = codec.getOutputImage(i)?.use { aBitmap(it) }
                codec.releaseOutputBuffer(i, false)
                if (!final) ultim = info.presentationTimeUs
                return bitmap
            }
            codec.releaseOutputBuffer(i, false)
            if (final) break
        }
        return null
    }

    fun tanca() {
        codec.release()
        extractor.release()
    }

    private fun alimenta() {
        while (!entradaAcabada) {
            val i = codec.dequeueInputBuffer(0)
            if (i < 0) return
            val mida = extractor.readSampleData(codec.getInputBuffer(i)!!, 0)
            if (mida < 0) {
                codec.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                entradaAcabada = true
            } else {
                codec.queueInputBuffer(i, 0, mida, extractor.sampleTime, 0)
                extractor.advance()
            }
        }
    }

    private fun enter(clau: String, perDefecte: Int) =
        if (format.containsKey(clau)) format.getInteger(clau) else perDefecte

    /** De YUV 4:2:0, de 8 o de 10 bits, a un bitmap RGB. */
    private fun aBitmap(imatge: Image): Bitmap {
        // De les mostres de 10 bits (P010) n'agafem el byte alt.
        val alt10 = when {
            imatge.format == ImageFormat.YUV_420_888 -> 0
            Build.VERSION.SDK_INT >= 31 && imatge.format == ImageFormat.YCBCR_P010 -> 1
            else -> throw IllegalStateException("Format de vídeo ${imatge.format}")
        }
        val retall = imatge.cropRect
        val ample = retall.width()
        val alt = retall.height()
        // Els pesos del vermell i el blau segons l'estàndard del vídeo.
        val (kr, kb) = when (enter(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT709)) {
            MediaFormat.COLOR_STANDARD_BT2020 -> 0.2627 to 0.0593
            MediaFormat.COLOR_STANDARD_BT601_PAL,
            MediaFormat.COLOR_STANDARD_BT601_NTSC,
            -> 0.299 to 0.114
            else -> 0.2126 to 0.0722
        }
        val ple = enter(MediaFormat.KEY_COLOR_RANGE, 0) == MediaFormat.COLOR_RANGE_FULL
        val zero = if (ple) 0 else 16
        val ey = if (ple) 1.0 else 255.0 / 219
        val ec = if (ple) 1.0 else 255.0 / 224
        // En coma fixa: 16 bits de decimals.
        fun fix(v: Double) = (v * 65536).toInt()
        val fy = fix(ey)
        val rv = fix(2 * (1 - kr) * ec)
        val bu = fix(2 * (1 - kb) * ec)
        val gu = fix(2 * (1 - kb) * kb / (1 - kr - kb) * ec)
        val gv = fix(2 * (1 - kr) * kr / (1 - kr - kb) * ec)

        val (py, pu, pv) = imatge.planes
        val by = py.buffer
        val bufU = pu.buffer
        val bufV = pv.buffer
        val pixels = IntArray(ample * alt)
        for (f in 0 until alt) {
            val filaY = (retall.top + f) * py.rowStride
            val filaU = (retall.top + f) / 2 * pu.rowStride
            val filaV = (retall.top + f) / 2 * pv.rowStride
            for (c in 0 until ample) {
                val x = retall.left + c
                val y = ((by.get(filaY + x * py.pixelStride + alt10).toInt() and 0xFF) - zero) * fy
                val u = (bufU.get(filaU + x / 2 * pu.pixelStride + alt10).toInt() and 0xFF) - 128
                val v = (bufV.get(filaV + x / 2 * pv.pixelStride + alt10).toInt() and 0xFF) - 128
                val r = ((y + rv * v) shr 16).coerceIn(0, 255)
                val g = ((y - gu * u - gv * v) shr 16).coerceIn(0, 255)
                val b = ((y + bu * u) shr 16).coerceIn(0, 255)
                pixels[f * ample + c] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
        return Bitmap.createBitmap(pixels, ample, alt, Bitmap.Config.ARGB_8888)
    }
}
