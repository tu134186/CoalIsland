#!/bin/sh
# 打包交付：总包 = 版本文件夹(IPA + 源码zip + 使用说明)
set -e
VER="$1"
[ -z "$VER" ] && echo "用法: ./package.sh 1.3" && exit 1

ROOT=/var/minis/workspace/CoalIsland
DIST="$ROOT/dist"
NAME="CoalIsland-v$VER"
TMP="/tmp/pkg_$VER"

rm -rf "$TMP"
mkdir -p "$TMP/$NAME"

cp "$DIST/CoalIsland-v$VER.ipa" "$TMP/$NAME/$NAME.ipa"

cd "$ROOT"
rm -f /tmp/src_$VER.zip
zip -qr "/tmp/src_$VER.zip" Sources Widget Resources Support project.yml README.md .github .gitignore make_icon.py
cp "/tmp/src_$VER.zip" "$TMP/$NAME/$NAME-源码.zip"
cp README.md "$TMP/$NAME/使用说明.md"

cd "$TMP"
rm -f "$DIST/$NAME-总包.zip"
zip -qry "$DIST/$NAME-总包.zip" "$NAME"

echo "=== 产物 ==="
ls -lh "$DIST" | grep "$VER"
echo "=== md5 ==="
cd "$DIST"
md5sum "$NAME-总包.zip" "$NAME.ipa"
