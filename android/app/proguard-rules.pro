# Shovels away the SnakeYAML/java.beans errors
-keep class org.yaml.snakeyaml.** { *; }
-dontwarn java.beans.**

# Often needed for Speech-to-Text and AI plugins
-keep class com.csdcorp.speech_to_text.** { *; }
-keep class com.eyedeadevelopment.fluttertts.** { *; }