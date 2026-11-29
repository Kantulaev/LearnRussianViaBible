# Keep Room & WorkManager generated _Impl classes (fixes WorkDatabase crash in release R8 builds)
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**
