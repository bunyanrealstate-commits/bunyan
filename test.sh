set +e
A=com.bunyan.farsh/.MainActivity; S(){ adb exec-out screencap -p > out/$1.png; }; T(){ adb shell input tap $1 $2; sleep ${3:-1.5}; }; W(){ adb shell input swipe $1 $2 $3 $4 ${5:-600}; sleep 1; }
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r out/Bunyan-Farsh.apk; adb shell pm grant com.bunyan.farsh android.permission.CAMERA; adb logcat -c
adb shell am start -W -n $A --ez demo true; sleep 10
T 900 2190; W 540 1250 240 950; T 810 1960 3; S 1
adb shell input keyevent 4; sleep 1
W 150 2190 1000 2190 300; W 150 2190 1000 2190 300; T 600 2190 2; W 540 1250 800 1150; S 2
T 540 400; S 3
T 660 175 2; T 500 1100 2; T 500 1100; S 4
T 660 175 1; T 900 175 1; S 5; adb shell "input tap 540 1200 & input tap 540 1200"; sleep 3; S 6
adb shell am force-stop com.bunyan.farsh
U=$(gh api repos/google-ar/arcore-android-sdk/releases --jq '.[].assets[]|select(.name|test("emulator"))|.browser_download_url' | head -1)
curl -sL -o /tmp/ar.apk "$U"; adb install -r -g /tmp/ar.apk > out/auto.txt 2>&1
ls -R $ANDROID_HOME/emulator/resources | grep -iE 'macro|walk|track|scene|pb$' | head -40 >> out/auto.txt; adb emu help automation >> out/auto.txt; adb emu help physics >> out/auto.txt
adb shell wm size 540x1170; adb shell wm density 210; sleep 3
adb shell am start -W -n $A --ez nodepth true; sleep 12
M=$ANDROID_HOME/emulator/resources/macros
for r in 1 2 3; do for m in Track_horizontal_plane Walk_to_image_room; do adb emu automation play $M/$m; sleep 13; adb emu automation stop-play; done; done
adb emu automation play $M/Track_horizontal_plane; sleep 8; S 7; adb shell input tap 450 1070; sleep 2; S 8; sleep 5; S 9
adb logcat -d | grep -E 'farsh *:|FATAL|ARCoreError|VIO|vio' | cut -c1-250 | tail -150 > out/log.txt
true
