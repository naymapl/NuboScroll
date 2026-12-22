#!/bin/zsh
# Wydaje nową wersję na GitHubie.
# Dopisuje do opisu linię „SHA-256: …”, którą sprawdza aktualizator w aplikacji.
#
# Użycie: ./scripts/release.sh 0.3.1 opis.md
set -euo pipefail
VERSION="${1:?Podaj wersję, np. 0.3.1}"
NOTES="${2:?Podaj plik z opisem wydania (Markdown)}"
NOTES="${NOTES:A}"
cd "${0:A:h}/.."

[[ "$VERSION" =~ '^[0-9]+(\.[0-9]+)+$' ]] || { echo "Niepoprawny numer wersji: $VERSION"; exit 1; }
OTHER=$(git status --porcelain | grep -vE ' Resources/(Info.plist|pl.lproj/)' || true)
[[ -z "$OTHER" ]] || { echo "Najpierw zatwierdź zmiany:"; echo "$OTHER"; exit 1; }

PLIST=Resources/Info.plist
if [[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' $PLIST)" != "$VERSION" ]]; then
  BUILD=$(( $(sed -nE 's|.*<key>CFBundleVersion</key><string>([0-9]+)</string>.*|\1|p' $PLIST) + 1 ))
  sed -i '' -E "s|(<key>CFBundleShortVersionString</key><string>)[^<]*|\1$VERSION|; s|(<key>CFBundleVersion</key><string>)[^<]*|\1$BUILD|" $PLIST
fi

./scripts/check-strings.sh
swift test
./scripts/build.sh --release
ZIP=.build/NuboScroll.zip
rm -f $ZIP
ditto -c -k --keepParent .build/NuboScroll.app $ZIP
SHA=$(shasum -a 256 $ZIP | cut -d' ' -f1)

git add $PLIST Resources/pl.lproj
git diff --cached --quiet || git commit -m "Wersja $VERSION"
git push

BODY=$(mktemp); trap 'rm -f $BODY' EXIT
{ cat "$NOTES"; printf '\n\n---\nSHA-256: `%s`\n' "$SHA"; } > "$BODY"
gh release create "v$VERSION" $ZIP --target "$(git rev-parse HEAD)" --title "NuboScroll $VERSION" --notes-file "$BODY"
echo "Wydano NuboScroll $VERSION (SHA-256 $SHA)"
