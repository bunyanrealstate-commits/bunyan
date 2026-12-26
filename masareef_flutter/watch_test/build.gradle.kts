plugins { kotlin("jvm") version "1.9.24" }
repositories { mavenCentral() ; google() }
dependencies { compileOnly("org.robolectric:android-all:14-robolectric-10818077"); testImplementation("org.robolectric:android-all:14-robolectric-10818077"); testImplementation("org.robolectric:robolectric:4.13"); testImplementation("junit:junit:4.13.2") }
tasks.test { testLogging.showStandardStreams=true; testLogging.exceptionFormat=org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL }
