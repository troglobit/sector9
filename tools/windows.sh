#!/bin/sh
# SPDX-License-Identifier: ISC
# Cross-builds Sector_Nine-<version>-win64.zip in the current directory:
# sector9.exe with its DLLs, music and voices in one folder, to unpack
# and run.
#
# SDL2 and SDL2_mixer are the MinGW builds from libsdl.org.  That
# SDL2_mixer plays MOD files with libxmp, loaded at run time, so
# libxmp.dll comes along from the SDL2_mixer runtime package.
#
# Needs gcc-mingw-w64-x86-64, make, pkg-config, wget, unzip and zip.
set -e

SDL=2.32.8
MIXER=2.8.1
HOST=x86_64-w64-mingw32
VERSION=$(sed -n '1s/.*(\(.*\)).*/\1/p' debian/changelog)
DIR=Sector_Nine-$VERSION
NAME=$DIR-win64.zip

top=$(pwd)
work=$top/build/windows
sdl=$work/SDL2-$SDL/$HOST
mixer=$work/SDL2_mixer-$MIXER/$HOST
out=$work/$DIR

# The DLLs in these go into the zip as they are, so each download has to
# match its SHA-256.  Update them together with SDL and MIXER above.
fetch()
{
	[ -f "$work/$2" ] || wget -q -O "$work/$2" "$1/$2"
	echo "$3  $work/$2" | sha256sum -c --quiet - || { rm -f "$work/$2"; exit 1; }
}

mkdir -p "$work"
cd "$work"

fetch https://github.com/libsdl-org/SDL/releases/download/release-$SDL SDL2-devel-$SDL-mingw.tar.gz \
	f590b3707689562483ded05bf15eaf0f5d33eb97f49d0fd3b894225fe17cc52b
fetch https://github.com/libsdl-org/SDL_mixer/releases/download/release-$MIXER SDL2_mixer-devel-$MIXER-mingw.tar.gz \
	b6c98eecd308aa9922ede0aac466bb5dea6c3e9b9b59dd496009f778c90d83d7
fetch https://github.com/libsdl-org/SDL_mixer/releases/download/release-$MIXER SDL2_mixer-$MIXER-win32-x64.zip \
	ddd4454f9157a01259ac0fd6d9a99663305a358f19f828867064a2186b0f198f
tar -xzf SDL2-devel-$SDL-mingw.tar.gz
tar -xzf SDL2_mixer-devel-$MIXER-mingw.tar.gz
rm -rf runtime
unzip -q -d runtime SDL2_mixer-$MIXER-win32-x64.zip

# A copy of the sources, without any objects built for Linux at the top
rm -rf src-copy "$out"
mkdir -p src-copy/src
cp "$top/Makefile" src-copy/
cp "$top"/src/*.[ch] src-copy/src/

# The icon Explorer shows for sector9.exe, linked in by way of LDLIBS
echo "1 ICON \"$top/data/icons/sector9.ico\"" | $HOST-windres -o icon.o

# The .pc files name the directory SDL was built in, so pkg-config has to
# work out the prefix from where they are now
PKG_CONFIG="pkg-config --define-prefix" \
PKG_CONFIG_LIBDIR="$sdl/lib/pkgconfig:$mixer/lib/pkgconfig" \
LDLIBS="$work/icon.o" \
	make -C src-copy -j"$(nproc)" sector9 CC=$HOST-gcc LDFLAGS="-s -static-libgcc"

mkdir "$out"
cp src-copy/sector9.exe "$sdl/bin/SDL2.dll" "$mixer/bin/SDL2_mixer.dll" \
	runtime/optional/libxmp.dll "$out/"
cp -r "$top/music" "$top/voice" "$out/"
cp "$top/README.md" "$out/README.txt"
cp "$top/LICENSE" "$out/LICENSE.txt"
cp "$sdl/../LICENSE.txt" "$out/LICENSE.SDL2.txt"
cp "$mixer/../LICENSE.txt" "$out/LICENSE.SDL2_mixer.txt"
cp runtime/optional/LICENSE.xmp.txt "$out/"

# The compiler's own DLLs and SDL's are not part of Windows, so any the
# game asks for has to be in the folder
for dll in $($HOST-objdump -p "$out/sector9.exe" | awk '/DLL Name/ { print $3 }'); do
	case $dll in
	lib* | SDL*)
		[ -f "$out/$dll" ] || { echo "$dll is missing from the zip" >&2; exit 1; }
		;;
	esac
done

rm -f "$top/$NAME"
zip -q -r "$top/$NAME" "$DIR"

echo "$NAME"
