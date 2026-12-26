// تجربة خدمة الإشعارات (Watch.kt) على سيرفر وهمي قبل بناء التطبيق
plugins { kotlin("jvm") version "1.9.24" }
repositories { mavenCentral(); google() }
val aar by configurations.creating { isTransitive = false }
dependencies {
    val sdk = "org.robolectric:android-all:14-robolectric-10818077"
    compileOnly(sdk); testImplementation(sdk)
    testImplementation("org.robolectric:robolectric:4.13"); testImplementation("junit:junit:4.13.2")
    for (a in listOf("androidx.test:monitor:1.6.1", "androidx.tracing:tracing:1.0.0", "androidx.test:annotation:1.0.1", "androidx.lifecycle:lifecycle-runtime:2.5.1")) aar("$a@aar")
    testImplementation("androidx.annotation:annotation:1.3.0"); testImplementation("androidx.lifecycle:lifecycle-common:2.5.1")
    testImplementation(files(provider { aar.files.map { f -> zipTree(f).matching { include("classes.jar") }.singleFile } }))
}
tasks.test { testLogging.showStandardStreams = true; testLogging.exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL }
