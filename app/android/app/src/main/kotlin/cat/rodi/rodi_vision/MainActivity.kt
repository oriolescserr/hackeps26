package cat.rodi.rodi_vision

import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Matrix
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private var video: MediaMetadataRetriever? = null
    private var camiVideo: String? = null

    /** Només si [video] falla amb aquest vídeo. */
    private var descodificador: DescodificadorVideo? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val missatger = flutterEngine.dartExecutor.binaryMessenger
        // En un fil a part: treure un fotograma és lent i la pantalla no s'ha d'aturar.
        val fil = missatger.makeBackgroundTaskQueue()
        MethodChannel(missatger, "rodi/video", StandardMethodCodec.INSTANCE, fil)
            .setMethodCallHandler { crida, resultat ->
                try {
                    resultat.success(respon(crida))
                } catch (e: Exception) {
                    resultat.error("VIDEO", e.message, null)
                }
            }
        // Aquest va al fil principal: obre la pantalla del sistema per triar on.
        MethodChannel(missatger, "rodi/baixades").setMethodCallHandler { crida, resultat ->
            triaOn(crida, resultat)
        }
    }

    /** El fitxer que espera que es triï on desar-lo. */
    private class Pendent(val bytes: ByteArray, val resultat: MethodChannel.Result)

    private var pendent: Pendent? = null

    private fun triaOn(crida: MethodCall, resultat: MethodChannel.Result) {
        if (pendent != null) {
            resultat.error("BAIXADES", "Ja s'està triant on desar un fitxer.", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = crida.argument<String>("mime")
            putExtra(Intent.EXTRA_TITLE, crida.argument<String>("nom"))
        }
        pendent = Pendent(crida.argument<ByteArray>("bytes")!!, resultat)
        try {
            startActivityForResult(intent, CODI_DESA)
        } catch (e: ActivityNotFoundException) {
            pendent = null
            resultat.error("BAIXADES", "El mòbil no té cap app de fitxers.", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != CODI_DESA) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val fitxer = pendent ?: return
        pendent = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            fitxer.resultat.success(null)
            return
        }
        // Fora del fil principal: el lloc triat pot ser al núvol.
        Thread {
            try {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(fitxer.bytes) }
                val nom = nomDe(uri)
                runOnUiThread { fitxer.resultat.success(nom) }
            } catch (e: Exception) {
                // Que no en quedi un fitxer buit.
                runCatching { DocumentsContract.deleteDocument(contentResolver, uri) }
                runOnUiThread { fitxer.resultat.error("BAIXADES", e.message, null) }
            }
        }.start()
    }

    /** El nom amb què ha quedat: es pot canviar en triar el lloc. */
    private fun nomDe(uri: Uri): String {
        val nom = runCatching {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        }.getOrNull()
        return nom ?: "el lloc triat"
    }

    private fun respon(crida: MethodCall): Any? = when (crida.method) {
        "obre" -> {
            tancaVideo()
            val lector = MediaMetadataRetriever()
            camiVideo = crida.arguments as String
            lector.setDataSource(camiVideo)
            video = lector
            lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)!!.toInt()
        }
        "fotograma" -> fotograma((crida.arguments as Number).toLong())
        "tanca" -> {
            tancaVideo()
            null
        }
        else -> throw IllegalArgumentException(crida.method)
    }

    private fun tancaVideo() {
        video?.release()
        video = null
        descodificador?.tanca()
        descodificador = null
    }

    /**
     * El camí de reserva es queda per a tot el vídeo: cada intent fallit del sistema
     * costa un segon.
     */
    private fun original(microsegons: Long): Bitmap? {
        val lector = video ?: return null
        if (descodificador == null) {
            lector.getFrameAtTime(microsegons, MediaMetadataRetriever.OPTION_CLOSEST)
                ?.let { return it }
            descodificador = DescodificadorVideo(camiVideo!!)
        }
        val bitmap = descodificador!!.fotograma(microsegons) ?: return null
        val graus = lector
            .extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)
            ?.toFloat() ?: 0f
        if (graus == 0f) return bitmap
        val gir = Matrix().apply { postRotate(graus) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, gir, true)
    }

    /** El fotograma més proper a l'instant, en RGBA. El bitmap ja surt girat. */
    private fun fotograma(microsegons: Long): Map<String, Any>? {
        val original = original(microsegons) ?: return null
        val llarg = maxOf(original.width, original.height)
        // Un vídeo 4K s'abaixa: el model treballa a 640 px i els vídeos de Rodi són de 720.
        val escala = minOf(1.0, 1280.0 / llarg)
        val bitmap = if (escala < 1.0) {
            Bitmap.createScaledBitmap(
                original,
                Math.round(original.width * escala).toInt(),
                Math.round(original.height * escala).toInt(),
                true,
            )
        } else {
            original
        }
        val rgba = if (bitmap.config == Bitmap.Config.ARGB_8888) {
            bitmap
        } else {
            bitmap.copy(Bitmap.Config.ARGB_8888, false)
        }
        val bytes = ByteBuffer.allocate(rgba.width * rgba.height * 4)
        rgba.copyPixelsToBuffer(bytes)
        return mapOf("ample" to rgba.width, "alt" to rgba.height, "rgba" to bytes.array())
    }

    private companion object {
        const val CODI_DESA = 7301
    }
}
