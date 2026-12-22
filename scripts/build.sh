#!/bin/zsh
# Buduje .build/NuboScroll.app. Z opcją --install zastępuje kopię w /Applications i ją uruchamia.
# Stały certyfikat sprawia, że macOS pamięta zgodę między wersjami.
set -e
cd "${0:A:h}/.."
IDENTITY="NuboScroll Local Signing"
if ! security find-certificate -c "$IDENTITY" >/dev/null 2>&1; then
  [[ "$1" == "--release" ]] && { echo "Brak certyfikatu „$IDENTITY” w pęku kluczy."; exit 1; }
  echo "Brak certyfikatu „$IDENTITY”: podpis tymczasowy, zgoda systemu przepadnie po przebudowie."
  IDENTITY="-"
fi

swift build -c release
APP=.build/NuboScroll.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/Info.plist "$APP/Contents/"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/NuboScroll" "$APP/Contents/MacOS/"
codesign --force --sign "$IDENTITY" "$APP"
codesign --verify --strict "$APP"
echo "Gotowe: $PWD/$APP"

if [[ "$1" == "--install" ]]; then
  pkill -x NuboScroll || true
  while pgrep -x NuboScroll >/dev/null; do sleep 0.2; done
  rm -rf /Applications/NuboScroll.app
  ditto "$APP" /Applications/NuboScroll.app
  open /Applications/NuboScroll.app
  echo "Zainstalowano w /Applications."
fi
