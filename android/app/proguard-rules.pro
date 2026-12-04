# Keep Room database implementations (fixes R8 stripping WorkDatabase_Impl on release startup)
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }

# Keep AndroidX App Startup initializers
-keep class androidx.startup.** { *; }
-keep class * implements androidx.startup.Initializer { *; }

# Keep Flutter, Firebase, and ML Kit reflective classes
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.google.firebase.** { *; }
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.** { *; }

-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
-dontwarn com.google.errorprone.annotations.**
