#!/usr/bin/env bash
set -euo pipefail
apk=${1:?Pass the path to the signed APK}
sdk=${ANDROID_HOME:?Set ANDROID_HOME}
tools=$(find "$sdk/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
"$tools/apksigner" verify --verbose --print-certs "$apk"
"$tools/aapt" dump badging "$apk" > apk-badging.txt
grep -F "package: name='com.datenzwerg.finamp.eink'" apk-badging.txt
grep -F "application-label:'Finamp E-Ink'" apk-badging.txt
grep -Fx "native-code: 'arm64-v8a'" apk-badging.txt
grep -F "targetSdkVersion:'36'" apk-badging.txt
"$sdk/cmdline-tools/latest/bin/apkanalyzer" manifest print "$apk" > apk-manifest.xml
python3 tools/eink/verify_manifest.py apk-manifest.xml
