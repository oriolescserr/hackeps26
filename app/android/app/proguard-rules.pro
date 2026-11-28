# ML Kit: només fem servir el reconeixement de text llatí. Els altres alfabets són
# dependències opcionals que no incloem.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit carrega classes per reflexió: si R8 les reanomena o les treu, la release
# falla amb un NullPointerException en llegir la primera foto.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google_mlkit_text_recognition.** { *; }
-keep class com.google_mlkit_commons.** { *; }

# ONNX Runtime es crida des de codi natiu.
-keep class ai.onnxruntime.** { *; }
