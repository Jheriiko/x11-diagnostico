#!/bin/bash
R="$PWD/report.txt"; : > "$R"
say() { echo "$*" | tee -a "$R"; }
sec() { say ""; say "=== $* ==="; }

sec "Clonando"
git clone --recursive --shallow-submodules --depth 1 https://github.com/termux/termux-x11 x11 > clone1.log 2>&1 \
  || { say "ERROR clonando termux-x11:"; tail -15 clone1.log | tee -a "$R"; }
git clone --depth 1 --branch v0.119.0-beta.3 https://github.com/termux/termux-app app > clone2.log 2>&1 \
  || { say "ERROR clonando termux-app:"; tail -15 clone2.log | tee -a "$R"; }

sec "termux-x11: commit y submódulos"
{ git -C x11 log -1 --format='%h %ad %s' --date=short
  echo "-- submódulos:"; git -C x11 submodule status
  echo "-- .gitmodules:"; cat x11/.gitmodules; } 2>&1 | tee -a "$R"

for P in x11 app; do
  sec "$P: Gradle wrapper"
  grep -h distributionUrl "$P"/gradle/wrapper/gradle-wrapper.properties 2>&1 | tee -a "$R"
  sec "$P: plugins y versiones (AGP, Kotlin)"
  grep -rnE "com.android.tools.build|com.android.application|com.android.library|agp|kotlin" \
    --include=*.gradle --include=*.kts --include=*.toml --include=*.properties "$P" 2>/dev/null \
    | grep -v "/build/" | head -30 | tee -a "$R"
  sec "$P: SDK, NDK, CMake, Java, ABI, namespace"
  grep -rnE "compileSdk|minSdk|targetSdk|ndkVersion|abiFilters|cmake|externalNativeBuild|sourceCompatibility|targetCompatibility|jvmTarget|applicationId|namespace" \
    --include=*.gradle --include=*.kts "$P" 2>/dev/null | grep -v "/build/" | head -60 | tee -a "$R"
done

sec "termux-x11: estructura"
{ ls -la x11
  echo "-- archivos de build:"
  find x11 -maxdepth 3 \( -name 'build.gradle*' -o -name 'settings.gradle*' -o -name CMakeLists.txt -o -name Android.mk -o -name Application.mk \) -not -path '*/.git/*'
  echo "-- tamaño:"; du -sh x11 2>/dev/null; du -sh x11/* 2>/dev/null | sort -h | tail -8
  echo "-- código nativo (.c/.cpp/.h):"; find x11 \( -name '*.c' -o -name '*.cpp' -o -name '*.h' \) -not -path '*/.git/*' | wc -l
  echo "-- código Java/Kotlin:"; find x11 \( -name '*.java' -o -name '*.kt' \) -not -path '*/.git/*' | wc -l
  echo "-- paquetes Java:"; find x11 -path '*src/main/java/*' -type d | sed 's#.*src/main/java/##' | sort -u | head -30
} 2>&1 | tee -a "$R"

sec "Cuánto pega cambiar el paquete com.termux.x11"
{ echo "Archivos que lo mencionan (por tipo):"
  grep -rIl "com\.termux\.x11" x11 --exclude-dir=.git 2>/dev/null | sed 's/.*\.//' | sort | uniq -c | sort -rn
  echo "Total de líneas con la mención:"; grep -rI "com\.termux\.x11" x11 --exclude-dir=.git 2>/dev/null | wc -l
  echo "-- Rutas JNI/paquete en C/C++:"
  grep -rIn "com/termux/x11\|com_termux_x11" x11 --include=*.c --include=*.cpp --include=*.h 2>/dev/null | head -20
  echo "-- Menciones en XML y Gradle:"
  grep -rIn "com\.termux\.x11" x11 --include=*.xml --include=*.gradle* --include=*.kts 2>/dev/null | head -30
} 2>&1 | tee -a "$R"

sec "Manifiesto de termux-x11"
find x11 -name AndroidManifest.xml -not -path '*/build/*' -exec sh -c 'echo "-- $1"; cat "$1"' _ {} \; 2>&1 | head -160 | tee -a "$R"

sec "Cómo arranca el servidor (app_process, CLASSPATH, intents, nombre de paquete)"
grep -rnE "app_process|CLASSPATH|CmdEntryPoint|am start|am broadcast|getLaunchIntent|APPLICATION_ID|getPackageName" \
  x11 --include=*.java --include=*.kt --include=*.sh --include=*.c --include=*.cpp 2>/dev/null | head -50 | tee -a "$R"

sec "Rutas de Termux dentro de termux-x11"
grep -rnE "/data/data/com\.termux|com\.termux/files" x11 --exclude-dir=.git 2>/dev/null | head -30 | tee -a "$R"

sec "Choques de nombres de clase entre termux-x11 y termux-app"
find x11 -path '*src/main/java*' \( -name '*.java' -o -name '*.kt' \) -printf '%f\n' | sort -u > x11_names.txt
find app -path '*src/main/java*' \( -name '*.java' -o -name '*.kt' \) -printf '%f\n' | sort -u > app_names.txt
{ echo "Nombres repetidos (vacío = sin choques):"; comm -12 x11_names.txt app_names.txt; } 2>&1 | tee -a "$R"

sec "Fin del diagnóstico estático"
