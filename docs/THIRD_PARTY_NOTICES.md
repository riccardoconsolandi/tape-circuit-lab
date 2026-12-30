# Third-party notices

These notices cover the components copied into the built macOS application.
The license texts named below are in the `licenses` folder next to this file
(`Contents/Resources/licenses` inside the application).

## Audio libraries inside libsndfile

The `soundfile` Python package ships one dynamic library,
`libsndfile_arm64.dylib`, built by
[libsndfile-binaries](https://github.com/bastibe/libsndfile-binaries/tree/a3e6f9769d0c7e91d2d036cf0fdbe5b4bbf18b87).
It contains libsndfile and, statically linked, the libraries below. Versions
were matched between the strings in the shipped library and `mac_build.sh` at
that commit. TAPE Circuit Lab does not modify them.

| Library | Copyright | License text | Source |
|---|---|---|---|
| libsndfile 1.2.2 | Erik de Castro Lopo and contributors | `libsndfile-LGPL-2.1.txt` | [libsndfile-1.2.2.tar.xz](https://github.com/libsndfile/libsndfile/releases/download/1.2.2/libsndfile-1.2.2.tar.xz) |
| mpg123 1.32.3 | Michael Hipp and others | `mpg123-LGPL-2.1.txt` | [mpg123-1.32.3.tar.bz2](https://sourceforge.net/projects/mpg123/files/mpg123/1.32.3/mpg123-1.32.3.tar.bz2) |
| LAME 3.100 ([mp3dev.org](https://www.mp3dev.org)) | The LAME project | `LAME-LGPL-2.txt` | [lame-3.100.tar.gz](https://sourceforge.net/projects/lame/files/lame/3.100/lame-3.100.tar.gz) |
| libogg 1.3.5 | Xiph.org Foundation | `libogg-BSD.txt` | [libogg-1.3.5.tar.gz](https://downloads.xiph.org/releases/ogg/libogg-1.3.5.tar.gz) |
| libvorbis 1.3.7 | Xiph.org Foundation | `libvorbis-BSD.txt` | [libvorbis-1.3.7.tar.gz](https://downloads.xiph.org/releases/vorbis/libvorbis-1.3.7.tar.gz) |
| FLAC 1.4.3 (libFLAC) | Josh Coalson, Xiph.Org Foundation | `FLAC-BSD.txt` | [flac-1.4.3.tar.xz](https://downloads.xiph.org/releases/flac/flac-1.4.3.tar.xz) |
| Opus 1.4 | Xiph.Org, Skype Limited, Octasic and others | `Opus-BSD.txt` | [opus-1.4.tar.gz](https://downloads.xiph.org/releases/opus/opus-1.4.tar.gz) |

The LGPL lets you replace the library with your own build. It is the separate
file named above, under `Contents/Resources/Runtime/backend/.packages/_soundfile_data/`.
After replacing it, sign the application again, for example with
`codesign --force --deep --sign - "TAPE Circuit Lab.app"`.

libsndfile also includes the following code.

### ALAC

Copyright (c) 2011 Apple Inc. All rights reserved.
Copyright (C) 2012-2014 Erik de Castro Lopo.
Licensed under the Apache License, Version 2.0 (`ALAC-Apache-2.0.txt`).

### GSM 6.10

Copyright 1992, 1993, 1994 by Jutta Degener and Carsten Bormann,
Technische Universitaet Berlin

Any use of this software is permitted provided that this notice is not
removed and that neither the authors nor the Technische Universitaet Berlin
are deemed to have made any representations as to the suitability of this
software for any purpose nor are held responsible for any defects of
this software.  THERE IS ABSOLUTELY NO WARRANTY FOR THIS SOFTWARE.

As a matter of courtesy, the authors request to be informed about uses
this software has found, about bugs in this software, and about any
improvements that may be of general interest.

Berlin, 28.11.1994
Jutta Degener
Carsten Bormann

### G.72x

This source code is a product of Sun Microsystems, Inc. and is provided
for unrestricted use.  Users may copy or modify this source code without
charge. It is provided as is, with no warranty of any kind.

## Python packages

Each package keeps its license files in its `*.dist-info` folder under
`Contents/Resources/Runtime/backend`. SciPy's license file also covers
OpenBLAS, LAPACK and the GCC runtime libraries shipped with it. The list of
packages is in `THIRD_PARTY_LICENSES.md`.

## Flutter and Dart packages

Their notices are compiled into the editor, in
`Contents/Resources/Editor.app/Contents/Frameworks/App.framework/Resources/flutter_assets/NOTICES.Z`
(gzip).
