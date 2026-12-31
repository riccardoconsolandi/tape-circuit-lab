#!/bin/zsh
# Explicit online preparation for a fresh checkout. build-local.sh is offline.
set -eu
cd "${0:A:h:h}"
[[ "$(uname -m)" == arm64 ]] || { print -u2 'Run on Apple Silicon.'; exit 1; }
source scripts/python.sh
tape_find_python "$PWD"

deps="$PWD/build/deps"
mkdir -p "$deps/downloads"
for generated in python-pkg ngspice stage src site; do
  [[ ! -e "$deps/$generated" ]] || {
    print -u2 "Move the existing $deps/$generated aside before preparing a fresh tree."
    exit 1
  }
done

verified_download() {
  local url="$1" digest="$2" file="$deps/downloads/${1:t}"
  if [[ ! -f "$file" ]]; then
    /usr/bin/curl --fail --location --retry 3 --output "$file.partial" "$url"
    print -r -- "$digest  $file.partial" | /usr/bin/shasum -a 256 -c
    mv "$file.partial" "$file"
  fi
  print -r -- "$digest  $file" | /usr/bin/shasum -a 256 -c
}

verified_download https://www.python.org/ftp/python/3.13.17/python-3.13.17-macos11.pkg \
  3053592af66128269efab37fe7851a4894920b27c442aeec99ce4d34d17c07e3
verified_download https://downloads.sourceforge.net/project/ngspice/ng-spice-rework/47/ngspice-47.tar.gz \
  894e649651f1838a14095e5a5439e7d3aa63e87ede14d283173fda4fcdef675f

pkg="$deps/downloads/python-3.13.17-macos11.pkg"
signature=$(LC_ALL=C /usr/sbin/pkgutil --check-signature "$pkg")
print -r -- "$signature"
[[ "$signature" == *'Status: signed by a developer certificate issued by Apple for distribution'* &&
   "$signature" == *'Developer ID Installer: Python Software Foundation (BMM5U3QVKW)'* ]] || {
  print -u2 'The python.org installer signature could not be verified.'
  exit 1
}
/usr/sbin/pkgutil --expand-full "$pkg" "$deps/python-pkg"
mkdir -p "$deps/src/obj"
/usr/bin/tar -xzf "$deps/downloads/ngspice-47.tar.gz" -C "$deps/src"
(
  cd "$deps/src/obj"
  export MACOSX_DEPLOYMENT_TARGET=12.0
  ../ngspice-47/configure --prefix=/TAPE/ngspice --enable-xspice --enable-cider \
    --without-x --with-readline=no --with-fftw3=no --disable-openmp --disable-debug \
    CC=/usr/bin/clang CXX=/usr/bin/clang++ \
    CFLAGS="-O2 -arch arm64 -mmacosx-version-min=12.0 -ffile-prefix-map=$deps=." \
    LDFLAGS='-arch arm64 -mmacosx-version-min=12.0'
  /usr/bin/make -j"$(/usr/sbin/sysctl -n hw.logicalcpu)"
  # A neutral prefix: the folders of the build machine must not end up in the binaries.
  /usr/bin/make install DESTDIR="$deps/stage"
  mv "$deps/stage/TAPE/ngspice" "$deps/ngspice"
) > "$deps/ngspice-build.log" 2>&1

cp scripts/macos-runtime-requirements.txt "$deps/runtime-requirements.txt"
"$python" -m pip --isolated --disable-pip-version-check install --only-binary=:all: \
  --index-url https://pypi.org/simple --require-hashes --no-deps --no-compile \
  --platform macosx_12_0_arm64 --implementation cp --python-version 3.13 --abi cp313 \
  --target "$deps/site" --report "$deps/pip-report.json" -r "$deps/runtime-requirements.txt"
