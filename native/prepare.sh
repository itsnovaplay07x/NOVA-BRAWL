#!/usr/bin/env bash
set -euo pipefail
sdk=${ANDROID_HOME:?Set ANDROID_HOME}
tools=$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)
jar=$(find -L "$sdk/platforms" -name android.jar|sort -V|tail -1)
dest="$HOME/.local/share/godot/export_templates/4.7.2.stable"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
javac -source 8 -target 8 -classpath "$jar" -d "$work" native/NovaVault.java native/MusicFocus.java
"$tools/d8" --min-api 24 --lib "$jar" --output "$work" "$work"/games/novabrawl/lobby/*.class
mv "$work/classes.dex" "$work/classes2.dex"
if [ ! -e "$dest/base.apk" ]; then cp "$dest/android_release.apk" "$dest/base.apk"; fi
cp "$dest/base.apk" "$work/template.apk"
zip -qj "$work/template.apk" "$work/classes2.dex"
cp "$work/template.apk" "$dest/android_release.apk"
