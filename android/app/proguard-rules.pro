# Room calls the generated database constructor by reflection. R8 otherwise
# deletes WorkDatabase_Impl.<init> and the process dies in WorkManager's
# startup provider before Flutter runs.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.** { *; }
