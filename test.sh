set +e
A=com.bunyan.farsh/.MainActivity; S(){ adb exec-out screencap -p > out/$1.png; }
adb shell wm size; adb shell wm density
adb install -r out/Bunyan-Farsh.apk; adb shell pm grant com.bunyan.farsh android.permission.CAMERA; adb logcat -c
adb shell am start -W -n $A --ez demo true; sleep 8; S 1
# a card, then drag it, then sizes dialog, tape, film mode
adb shell input tap 900 2170; sleep 2; S 2
adb shell input swipe 540 1150 250 1000 700; sleep 1; S 3
adb shell input tap 620 2170; sleep 2; adb shell input swipe 540 1200 850 1100 600; sleep 1; S 4
adb shell am force-stop com.bunyan.farsh
# real AR with Google's emulator build of AR services
curl -sL -o /tmp/ar.apk https://github.com/google-ar/arcore-android-sdk/releases/download/v1.46.0/Google_Play_Services_for_AR_1.46.0_x86_for_emulator.apk; ls -la /tmp/ar.apk; adb install -r /tmp/ar.apk
adb shell am start -W -n $A; sleep 25; S 5
adb logcat -d | grep -iE 'farsh|AndroidRuntime|FATAL' | tail -150 > out/log.txt
true
