# The ML Kit text recognition plugin refers to the Chinese, Devanagari,
# Japanese and Korean recognizers. The app only uses the Latin one, so
# R8 should not fail on the missing classes.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**