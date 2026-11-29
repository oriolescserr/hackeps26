package cat.rodi.rodi_vision

import android.content.ContentValues
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.nio.ByteBuffer

class MainActivity : FlutterActivity() {
    private var video: MediaMetadataRetriever? = null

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
        MethodChannel(missatger, "rodi/baixades", StandardMethodCodec.INSTANCE, fil)
            .setMethodCallHandler { crida, resultat ->
                try {
                    resultat.success(desaBaixada(crida))
                } catch (e: Exception) {
                    resultat.error("BAIXADES", e.message, null)
                }
            }
    }

    /** Desa a Baixades. Null abans d'Android 10, que demanaria un permís. */
    private fun desaBaixada(crida: MethodCall): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val valors = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, crida.argument<String>("nom"))
            put(MediaStore.MediaColumns.MIME_TYPE, crida.argument<String>("mime"))
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, valors)
            ?: return null
        contentResolver.openOutputStream(uri)!!.use { it.write(crida.argument<ByteArray>("bytes")!!) }
        return "Baixades/${crida.argument<String>("nom")}"
    }

    private fun respon(crida: MethodCall): Any? = when (crida.method) {
        "obre" -> {
            video?.release()
            val lector = MediaMetadataRetriever()
            lector.setDataSource(crida.arguments as String)
            video = lector
            lector.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)!!.toInt()
        }
        "fotograma" -> fotograma((crida.arguments as Number).toLong())
        "tanca" -> {
            video?.release()
            video = null
            null
        }
        else -> throw IllegalArgumentException(crida.method)
    }

    /** El fotograma més proper a l'instant, en RGBA. El bitmap ja surt girat. */
    private fun fotograma(microsegons: Long): Map<String, Any>? {
        val original = video?.getFrameAtTime(microsegons, MediaMetadataRetriever.OPTION_CLOSEST)
            ?: return null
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
}
