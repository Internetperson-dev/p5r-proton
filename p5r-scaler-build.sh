#!/bin/sh
# Build the bundled P5R-Linux-Scaler and the libraries it needs.
#
# The Proton SDK image follows its distro's Wayland, libdrm and xkbcommon
# versions, which can be older than the minimums required by wlroots 0.20.
# Build those three dependencies into the scaler's private prefix when the
# host versions are too old, then let the upstream scaler build use them.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
src="$root/p5r-linux-scaler"
prefix="$src/build/prefix"
deps="$src/build/deps"
meson="$src/.venv/bin/meson"

die() {
	echo "p5r-scaler-build: $*" >&2
	exit 1
}

mkdir -p "$prefix" "$deps"

# Proton bundles Meson for the main build. Use that instead of downloading a
# second copy, and keep the generated shim inside the submodule's build tree.
if [ ! -x "$meson" ]; then
	mkdir -p "$(dirname -- "$meson")"
	cat >"$meson" <<EOF
#!/bin/sh
exec python3 "$root/meson/meson.py" "\$@"
EOF
	chmod +x "$meson"
fi

export PATH="$prefix/bin:$PATH"
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig:$prefix/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export CFLAGS="-I$prefix/include ${CFLAGS:-}"

fetch() {
	name=$1
	url=$2
	dest="$src/build/src/$name"
	tarball="$src/build/src/.$name.tar"

	if [ -f "$dest/meson.build" ]; then
		return
	fi

	echo "==> Downloading $name"
	rm -rf "$dest"
	mkdir -p "$src/build/src"
	curl -fL "$url" -o "$tarball"
	tar xf "$tarball" -C "$src/build/src"
	rm -f "$tarball"
	[ -f "$dest/meson.build" ] || die "downloaded $name is missing meson.build"
}

meson_install() {
	name=$1
	srcdir=$2
	shift 2

	builddir="$deps/$name"
	if [ -f "$builddir/build.ninja" ]; then
		"$meson" setup --reconfigure --prefix="$prefix" --libdir=lib \
			--buildtype=release -Ddefault_library=shared "$@" \
			"$builddir" "$srcdir"
	else
		"$meson" setup --prefix="$prefix" --libdir=lib \
			--buildtype=release -Ddefault_library=shared "$@" \
			"$builddir" "$srcdir"
	fi
	ninja -C "$builddir" install
}

# Wayland 1.24 added the server/client entry points that wlroots 0.20 uses.
if ! pkg-config --atleast-version=1.24.0 wayland-server; then
	fetch wayland-1.24.0 \
		"https://gitlab.freedesktop.org/wayland/wayland/-/archive/1.24.0/wayland-1.24.0.tar.gz"
	meson_install wayland "$src/build/src/wayland-1.24.0" \
		-Ddocumentation=false -Dtests=false -Ddtd_validation=false
fi

# wlroots 0.20 needs the amdgpu/atomic helpers from libdrm 2.4.129.
if ! pkg-config --atleast-version=2.4.129 libdrm; then
	fetch libdrm-2.4.129 \
		"https://dri.freedesktop.org/libdrm/libdrm-2.4.129.tar.xz"
	meson_install libdrm "$src/build/src/libdrm-2.4.129" \
		-Dtests=false -Dman-pages=disabled -Dvalgrind=disabled \
		-Dintel=disabled -Dradeon=disabled -Damdgpu=disabled \
		-Dnouveau=disabled -Dvmwgfx=disabled -Dfreedreno=disabled \
		-Dvc4=disabled -Detnaviv=disabled -Dcairo-tests=disabled
fi

# wlroots 0.20 needs the XKB state APIs from xkbcommon 1.8.
if ! pkg-config --atleast-version=1.8.0 xkbcommon; then
	fetch libxkbcommon-xkbcommon-1.8.0 \
		"https://github.com/xkbcommon/libxkbcommon/archive/refs/tags/xkbcommon-1.8.0.tar.gz"
	meson_install xkbcommon "$src/build/src/libxkbcommon-xkbcommon-1.8.0" \
		-Denable-x11=false -Denable-wayland=false -Denable-docs=false \
		-Denable-xkbregistry=false -Denable-tools=false \
		-Denable-bash-completion=false
fi

# wlroots' pixman renderer requires pixman 0.46 even though the top-level
# dependency check only asks for 0.43.
if ! pkg-config --atleast-version=0.46.0 pixman-1; then
	fetch pixman-0.46.0 \
		"https://cairographics.org/releases/pixman-0.46.0.tar.gz"
	meson_install pixman "$src/build/src/pixman-0.46.0" \
		-Dtests=disabled -Ddemos=disabled -Dgtk=disabled \
		-Dlibpng=disabled -Dopenmp=disabled
fi

# Meson records LDFLAGS only when a build directory is created. Drop build
# trees left over from before the RUNPATH was added so an incremental rerun
# does not keep producing a compositor that ignores its bundled libraries.
stale_rpath=0
for so in "$prefix"/lib/libwlroots-*.so; do
	[ -e "$so" ] || continue
	if ! readelf -d "$so" 2>/dev/null | grep -q '\$ORIGIN'; then
		stale_rpath=1
	fi
done
if [ "$stale_rpath" = 1 ]; then
	echo "==> Reconfiguring scaler for bundled-library RUNPATH"
	rm -rf "$src"/build/src/wlroots-*/build "$src/build/app"
fi

# The compositor and wlroots are packaged under build/, not installed to the
# prefix, so make both find the bundled libraries relative to themselves:
#   build/app/p5r-scaler       -> build/prefix/lib
#   build/prefix/lib/libwlroots -> build/prefix/lib
# Without the second entry the executable's RUNPATH would not be inherited by
# wlroots, and a private libdrm built above would be ignored at run time.
LDFLAGS="-Wl,-rpath,\$ORIGIN -Wl,-rpath,\$ORIGIN/../prefix/lib ${LDFLAGS:-}" \
	"$src/scripts/build.sh"
