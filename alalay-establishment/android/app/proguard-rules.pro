# google_mlkit_text_recognition references every script's options class, but
# ALALAY ships only the Latin recognizer (on-device). The other script models
# are intentionally not bundled.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
