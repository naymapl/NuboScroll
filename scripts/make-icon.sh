#!/bin/zsh
set -e
cd "${0:A:h}/.."
T=$(mktemp -d); trap 'rm -rf $T' EXIT
mkdir $T/AppIcon.iconset
swiftc -parse-as-library Sources/NuboScroll/NuboMark.swift scripts/MakeIcon.swift -o $T/make
$T/make $T/AppIcon.iconset
iconutil -c icns $T/AppIcon.iconset -o Resources/AppIcon.icns
