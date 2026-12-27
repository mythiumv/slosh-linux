#!/bin/sh
# Cuts your distribution's logo out of a picture, for fastfetch.
#   fetch-logo.sh <picture> <out.png>
set -e
. /etc/os-release
case " $ID $ID_LIKE " in *" arch "*) names="archlinux-logo $LOGO" ;; *) names="$LOGO $ID $ID-logo" ;; esac
for n in $names; do for d in /usr/share/pixmaps /usr/share/icons/hicolor/scalable/apps; do [ -n "$logo" ] || [ ! -f "$d/$n.svg" ] || logo=$d/$n.svg; done; done
[ -n "$logo" ] || { echo "no logo found for $ID" >&2; exit 1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# Without the tiny TM beside Arch's
sed '/<path d="m23[59]\./d' "$logo" | rsvg-convert -w 640 -h 640 -a -o "$t/mask.png"
square="crop='min(iw,ih)':'min(iw,ih)',scale=640:640:flags=area"
# A dark picture is brightened until it stands out from a dark terminal
light=$(ffmpeg -v error -i "file:$1" -frames:v 1 -vf "$square,scale=1:1:flags=area,format=gray" -f rawvideo - | od -An -tu1 | tr -d ' ')
gamma=$(awk "BEGIN { l = ($light + 1) / 256; g = log(l) / log(0.5); print (g < 1 ? 1 : g > 3.5 ? 3.5 : g) }")
mkdir -p "$(dirname "$2")"
ffmpeg -v error -y -i "file:$1" -i "$t/mask.png" -filter_complex "[0]$square,eq=gamma=$gamma,format=rgba[p];[1]scale=640:640:force_original_aspect_ratio=decrease,pad=640:640:-1:-1:color=#00000000,format=rgba,alphaextract[m];[p][m]alphamerge" -frames:v 1 "$t/logo.png"
cp "$t/logo.png" "$2.new"; mv -f "$2.new" "$2"
