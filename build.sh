#!/bin/bash
R="$PWD/report.txt"
{ echo ""; echo "=== Intento de compilación de termux-x11 (assembleDebug) ==="; } >> "$R"
[ -d x11 ] || { echo "No hay carpeta x11" >> "$R"; exit 0; }
SDKM="${ANDROID_HOME:-/usr/local/lib/android/sdk}/cmdline-tools/latest/bin/sdkmanager"
[ -x "$SDKM" ] || SDKM="sdkmanager"
yes | "$SDKM" --licenses >/dev/null 2>&1
cd x11 || exit 0
[ -f gradlew ] || { echo "No hay gradlew en x11" >> "$R"; exit 0; }
chmod +x gradlew
START=$(date +%s)
timeout 1800 ./gradlew assembleDebug --no-daemon --stacktrace > ../build.log 2>&1
RC=$?
echo "gradle terminó con código $RC en $(( $(date +%s) - START )) s" >> "$R"
echo "--- líneas clave ---" >> "$R"
grep -nE "BUILD (SUCCESSFUL|FAILED)|FAILURE|What went wrong|error:|Execution failed|NDK|not found|Could not|requires" ../build.log | head -40 >> "$R"
echo "--- últimas 40 líneas ---" >> "$R"
tail -40 ../build.log >> "$R"
echo "--- APK generados ---" >> "$R"
find . -name '*.apk' -exec ls -lh {} \; >> "$R" 2>/dev/null
exit 0
