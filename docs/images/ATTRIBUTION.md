# README images

All three renders use [Tidal contours](tidal-contours.svg), an original vector
seascape made for GlassQml. `adaptive-shadow.webp` repeats a lightened crop of
the same artwork behind both samples. No external photography, video, or
personal wallpaper is used. The artwork, captures, and capture source are
distributed under the project's [LGPL-3.0-or-later](../../LICENSE) license.

All three are Qt Quick renders of the real GlassQml module, captured in
`glassqml-dev` on ark with Qt 6.12.1, Wayland and the OpenGL RHI at 2x.
The tide times are example content, not live data.

## Reproduce

Inside `glassqml-dev` on ark, build with `scripts/build-dev`. With `TMPDIR`
set to a disk-backed workspace directory, Qt's `qmltestrunner`, Qt SVG,
Sway and ImageMagick installed, run from the checkout:

```sh
captures=$(mktemp -d "$TMPDIR/glassqml-readme.XXXXXX")
cp docs/images/{tst_readme_captures.qml,tidal-contours.svg} "$captures/"
scripts/with-headless-sway bash -euc '
    sockets=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
    swaymsg -s "${sockets[0]}" output HEADLESS-1 resolution 1920x1080
    exec env QT_SCALE_FACTOR=2 QT_QPA_PLATFORM=wayland QSG_RHI_BACKEND=opengl LIBGL_ALWAYS_SOFTWARE=1 \
        /usr/lib/qt6/bin/qmltestrunner -import "$PWD/build-dev" -input "$1"
' bash "$captures"
for name in hero adaptive-shadow surface; do
    magick "$captures/$name.png" -strip -define webp:lossless=true -define webp:method=6 "$captures/$name.webp"
done
```
