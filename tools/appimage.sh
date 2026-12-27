#!/bin/sh
# SPDX-License-Identifier: ISC
# Builds Sector_Nine-<version>-<arch>.AppImage in the current directory.
#
# SDL2 and SDL2_mixer are built from source and bundled: SDL2 with its
# video and audio backends loaded at run time from the host, SDL2_mixer
# with only WAV and MOD (libmodplug).  Build on the oldest distribution
# the AppImage should run on; CI uses Ubuntu 22.04.
#
# Needs a C compiler, make, pkg-config, wget, mksquashfs (squashfs-tools),
# libmodplug-dev, and the X11, Wayland, ALSA and PulseAudio development
# packages for SDL2 to build its backends.  See .github/workflows/build.yml.
set -e

SDL=2.32.8
MIXER=2.8.1
RUNTIME=20251108
ARCH=${ARCH:-$(uname -m)}
VERSION=$(sed -n '1s/.*(\(.*\)).*/\1/p' debian/changelog)
NAME=Sector_Nine-$VERSION-$ARCH.AppImage

top=$(pwd)
work=$top/build/appimage
stage=$work/stage
app=$work/AppDir
jobs=$(nproc)

# What is downloaded ends up in the AppImage, so each file has to match
# its SHA-256.  Update them together with SDL, MIXER and RUNTIME above.
fetch()
{
	[ -f "$work/$2" ] || wget -q -O "$work/$2" "$1/$2"
	echo "$3  $work/$2" | sha256sum -c --quiet - || { rm -f "$work/$2"; exit 1; }
}

mkdir -p "$work"
cd "$work"

if [ ! -f "$stage/lib/libSDL2-2.0.so.0" ]; then
	fetch https://github.com/libsdl-org/SDL/releases/download/release-$SDL SDL2-$SDL.tar.gz \
		0ca83e9c9b31e18288c7ec811108e58bac1f1bb5ec6577ad386830eac51c787e
	tar -xzf SDL2-$SDL.tar.gz
	(cd SDL2-$SDL && ./configure --prefix="$stage" --disable-static && make -j"$jobs" && make install)
fi

if [ ! -f "$stage/lib/libSDL2_mixer-2.0.so.0" ]; then
	fetch https://github.com/libsdl-org/SDL_mixer/releases/download/release-$MIXER SDL2_mixer-$MIXER.tar.gz \
		cb760211b056bfe44f4a1e180cc7cb201137e4d1572f2002cc1be728efd22660
	tar -xzf SDL2_mixer-$MIXER.tar.gz
	(cd SDL2_mixer-$MIXER && PKG_CONFIG_PATH="$stage/lib/pkgconfig" ./configure \
		--prefix="$stage" --disable-static \
		--disable-music-midi --disable-music-opus --disable-music-wavpack \
		--disable-music-gme --disable-music-ogg-vorbis --disable-music-flac-libflac \
		--disable-music-mp3-mpg123 --disable-music-mod-xmp \
		--enable-music-mod-modplug --disable-music-mod-modplug-shared &&
		make -j"$jobs" && make install)
fi

modplug=$(ldd "$stage/lib/libSDL2_mixer-2.0.so.0" | awk '/libmodplug/ { print $3 }')
if [ -z "$modplug" ]; then
	echo "SDL2_mixer was built without libmodplug, install libmodplug-dev" >&2
	exit 1
fi

# A copy of the tree, so the build here does not mix with the one at the top
rm -rf src-copy "$app"
mkdir src-copy
(cd "$top" && cp -r Makefile sector9.6 src music voice data "$work/src-copy/")
PKG_CONFIG_PATH="$stage/lib/pkgconfig" make -C src-copy -j"$jobs" install DESTDIR="$app" prefix=/usr

mkdir -p "$app/usr/lib"
cp -L "$stage/lib/libSDL2-2.0.so.0" "$stage/lib/libSDL2_mixer-2.0.so.0" "$app/usr/lib/"
cp -L "$modplug" "$app/usr/lib/"

if LD_LIBRARY_PATH="$app/usr/lib" ldd "$app/usr/bin/sector9" | grep 'not found'; then
	exit 1
fi

cp "$app/usr/share/applications/sector9.desktop" "$app/"
cp "$app/usr/share/icons/hicolor/256x256/apps/sector9.png" "$app/"
ln -s sector9.png "$app/.DirIcon"
cat > "$app/AppRun" <<'EOF'
#!/bin/sh
HERE=$(dirname "$(readlink -f "$0")")
export LD_LIBRARY_PATH="$HERE/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$HERE/usr/bin/sector9" "$@"
EOF
chmod +x "$app/AppRun"

case $ARCH in
x86_64)  sum=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
aarch64) sum=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
*)       echo "No runtime checksum for $ARCH" >&2; exit 1 ;;
esac
fetch https://github.com/AppImage/type2-runtime/releases/download/$RUNTIME "runtime-$ARCH" $sum
rm -f app.squashfs
mksquashfs "$app" app.squashfs -root-owned -noappend -comp zstd -quiet
cat "runtime-$ARCH" app.squashfs > "$top/$NAME"
chmod +x "$top/$NAME"

echo "$NAME"
