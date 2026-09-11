# Zzzap artwork

## Direction

The app icon is a cheerful, caffeinated mug with wide eyes, a smile, and three curls of steam.
The mug carries the personality while the surrounding macOS interface stays quiet and native.
Its subject is specific to Zzzap and does not suggest that the display remains on.

The menu-bar counterpart uses the system `mug` and `mug.fill` symbols because a small monochrome status item needs platform-native clarity rather than a miniature application icon.

## Palette

The palette is a committed sunny-cafe scheme:

- Sunrise: `#FFE48A`
- Honey: `#FFB84D`
- Clementine: `#FF8061`
- Ember: `#E9533F`
- Espresso: `#3A2633`
- Cream: `#FFF8E7`
- Mint table: `#59C3A5`

## Source and output

- `ZzzapIcon.svg` is the editable original artwork.
- `../Zzzap/Resources/Zzzap.icns` is the generated application resource.
- The icon contains no external image, font, SF Symbol, or licensed asset.

## Generate the ICNS file

Run from the repository root with the macOS system tools `sips` and `iconutil`:

```bash
workdir="$(mktemp -d)"
iconset="$workdir/Zzzap.iconset"
mkdir -p "$iconset"

sips -s format png Artwork/ZzzapIcon.svg --out "$workdir/icon-1024.png"

for spec in \
  '16 icon_16x16.png' \
  '32 icon_16x16@2x.png' \
  '32 icon_32x32.png' \
  '64 icon_32x32@2x.png' \
  '128 icon_128x128.png' \
  '256 icon_128x128@2x.png' \
  '256 icon_256x256.png' \
  '512 icon_256x256@2x.png' \
  '512 icon_512x512.png' \
  '1024 icon_512x512@2x.png'
do
  size="${spec%% *}"
  name="${spec#* }"
  sips -z "$size" "$size" "$workdir/icon-1024.png" --out "$iconset/$name"
done

iconutil --convert icns --output Zzzap/Resources/Zzzap.icns "$iconset"
```

The temporary directory is left under the system temporary location and can be removed after inspecting the generated representations.

## Review checklist

- The mug silhouette remains recognizable at 16 points.
- The eyes and smile remain legible at common Finder sizes.
- The icon reads against light, dark, and image-based desktop backgrounds.
- The design remains cheerful without looking like a notification or warning.
- The output contains the complete macOS icon representation set.
