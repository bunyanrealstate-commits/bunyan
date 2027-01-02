set +e
A=com.bunyan.farsh/.MainActivity; S(){ adb exec-out screencap -p > out/$1.png; }; T(){ adb shell input tap $1 $2; sleep ${3:-1.5}; }; W(){ adb shell input swipe $1 $2 $3 $4 ${5:-600}; sleep 1; }
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r out/Bunyan-Farsh.apk; adb shell pm grant com.bunyan.farsh android.permission.CAMERA; adb logcat -c
adb shell am start -W -n $A --ez demo true; sleep 8
T 900 2190; T 200 1960; T 750 1960 ; S 1          # bed + buttons
T 560 1960; S 2
T 840 1960 2; S 3                                  # size dialog
adb shell input keyevent 4; sleep 1; adb shell input keyevent 4; sleep 1
W 150 2190 1000 2190 300; W 150 2190 1000 2190 300; S 4   # scroll cards
T 600 2190 2; S 5
T 620 150 1; W 300 1000 300 1000 100; T 500 1100; S 6     # tape
adb shell am force-stop com.bunyan.farsh
gh api repos/google-ar/arcore-android-sdk/releases --jq '.[].assets[]|select(.name|test("emulator"))|.browser_download_url' | head -3 | tee out/arurl.txt
curl -sL -o /tmp/ar.apk "$(head -1 out/arurl.txt)"; ls -la /tmp/ar.apk >> out/arurl.txt; adb install -r -g /tmp/ar.apk >> out/arurl.txt 2>&1
adb shell am start -W -n $A; sleep 15; S 7
# move the virtual camera a little so AR finds the floor
adb emu sensor status > out/sensors.txt
for k in 1 2 3; do for x in -0.3 -0.2 -0.1 0 0.1 0.2 0.3 0.2 0.1 0 -0.1 -0.2; do adb emu physics record 2>/dev/null >/dev/null; adb emu virtualscene-image 2>/dev/null >/dev/null; adb emu sensor set position $x:0.0:0.$k >/dev/null; adb emu sensor set rotation -35:$(echo "$x*40"|bc):0 >/dev/null; sleep .4; done; done
S 8; T 900 2190 3; S 9
adb logcat -d | grep -iE 'farsh|AndroidRuntime|FATAL|ARCore|native  :' | tail -200 > out/log.txt
true
