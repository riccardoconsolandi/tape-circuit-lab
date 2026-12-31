# Third-party notices

These notices cover the components copied into the built macOS application.
The license texts named below are in the `licenses` folder next to this file
(`Contents/Resources/licenses` inside the application).

## Native runtime

| Component and measured version | License and provenance | Source |
|---|---|---|
| CPython 3.13.17 | Python Software Foundation and historical licenses in `CPython-3.13.17.txt`. Apple Silicon slice of the python.org installer, with relocatable load commands. | [CPython 3.13.17](https://www.python.org/ftp/python/3.13.17/Python-3.13.17.tar.xz) |
| ngspice 47 and its XSPICE models | Modified BSD, public domain and mixed terms in `ngspice-47.txt`. The table model is GPL-2.0-or-later. Built with XSPICE and CIDER, then packaged with a relocatable startup file. | [ngspice 47](https://sourceforge.net/projects/ngspice/files/ng-spice-rework/47/ngspice-47.tar.gz/download) |
| OpenSSL 3.5.9 | Apache 2.0 in `CPython-OpenSSL-expat.html`. Shipped by python.org as the SSL and crypto dylibs. | [OpenSSL 3.5.9](https://github.com/openssl/openssl/releases/tag/openssl-3.5.9) |
| SQLite 3.50.4 | Public domain, see `SQLite-public-domain.txt`. Linked into CPython's SQLite extension. | [SQLite 3.50.4](https://www.sqlite.org/2025/sqlite-autoconf-3500400.tar.gz) |
| XZ Utils / liblzma 5.2.3 | The liblzma core is in the public domain. The upstream XZ source distribution contains additional license terms. Linked into CPython's LZMA extension. | [XZ Utils 5.2.3](https://tukaani.org/xz/xz-5.2.3.tar.gz) |
| mpdecimal 4.0.1 | BSD-2-Clause in `mpdecimal-4.0.1.txt`. Linked into CPython's decimal extension. | [mpdecimal 4.0.1](https://www.bytereef.org/software/mpdecimal/releases/mpdecimal-4.0.1.tar.gz) |
| ncurses 6.5.20240427 | Permissive ncurses license in `ncurses-6.5.txt`. CPython ships ncurses and panel. | [ncurses 6.5](https://ftp.gnu.org/pub/gnu/ncurses/ncurses-6.5.tar.gz) |
| Expat 2.8.5 | MIT in `CPython-OpenSSL-expat.html`. Linked into CPython's XML parser. | [Expat 2.8.5](https://github.com/libexpat/libexpat/releases/tag/R_2_8_5) |
| OpenSSL 4.1.1 | Apache 2.0 in `OpenSSL-4.1.1.txt`. Linked into the cryptography wheel. | [OpenSSL 4.1.1](https://github.com/openssl/openssl/releases/tag/openssl-4.1.1) |

The ngspice build uses macOS system libraries and ships without X11, GNU
readline or FFTW. CPython's readline module uses the macOS libedit.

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
file named above, under `Contents/Resources/Runtime/Python.framework/Versions/3.13/lib/python3.13/site-packages/_soundfile_data/`.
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

Each wheel keeps its license files in its `*.dist-info` directory under
`Contents/Resources/Runtime/Python.framework/Versions/3.13/lib/python3.13/site-packages`.
NumPy and SciPy include OpenBLAS (reported as 0.3.33.112.0 and 0.3.31.dev
respectively), LAPACK, GCC runtimes and libquadmath. Their wheel license
files contain the terms, including the GCC Runtime Library Exception.
The corresponding sources must match the wheel builds. The upstream URLs are
[OpenBLAS](https://github.com/OpenMathLib/OpenBLAS),
[LAPACK](https://github.com/Reference-LAPACK/lapack) and
[GCC](https://gcc.gnu.org/git.html).

| Package | Version | Source distribution |
|---|---|---|
| annotated-types | 0.7.0 | [PyPI](https://pypi.org/project/annotated-types/0.7.0/) |
| anyio | 4.14.2 | [PyPI](https://pypi.org/project/anyio/4.14.2/) |
| attrs | 26.1.0 | [PyPI](https://pypi.org/project/attrs/26.1.0/) |
| certifi | 2026.11.20 | [PyPI](https://pypi.org/project/certifi/2026.11.20/) |
| cffi | 2.1.1 | [PyPI](https://pypi.org/project/cffi/2.1.1/) |
| click | 8.3.3 | [PyPI](https://pypi.org/project/click/8.3.3/) |
| cryptography | 51.0.1 | [PyPI](https://pypi.org/project/cryptography/51.0.1/) |
| h11 | 0.16.0 | [PyPI](https://pypi.org/project/h11/0.16.0/) |
| httpcore | 1.0.9 | [PyPI](https://pypi.org/project/httpcore/1.0.9/) |
| httpx | 0.28.1 | [PyPI](https://pypi.org/project/httpx/0.28.1/) |
| httpx-sse | 0.4.3 | [PyPI](https://pypi.org/project/httpx-sse/0.4.3/) |
| idna | 3.20 | [PyPI](https://pypi.org/project/idna/3.20/) |
| jsonschema | 4.26.0 | [PyPI](https://pypi.org/project/jsonschema/4.26.0/) |
| jsonschema-specifications | 2025.9.1 | [PyPI](https://pypi.org/project/jsonschema-specifications/2025.9.1/) |
| mcp | 1.30.0 | [PyPI](https://pypi.org/project/mcp/1.30.0/) |
| packaging | 26.3 | [PyPI](https://pypi.org/project/packaging/26.3/) |
| pycparser | 3.12 | [PyPI](https://pypi.org/project/pycparser/3.12/) |
| pydantic | 2.13.4 | [PyPI](https://pypi.org/project/pydantic/2.13.4/) |
| pydantic-settings | 2.14.2 | [PyPI](https://pypi.org/project/pydantic-settings/2.14.2/) |
| pydantic_core | 2.46.4 | [PyPI](https://pypi.org/project/pydantic_core/2.46.4/) |
| PyJWT | 2.15.0 | [PyPI](https://pypi.org/project/PyJWT/2.15.0/) |
| python-dotenv | 1.2.2 | [PyPI](https://pypi.org/project/python-dotenv/1.2.2/) |
| python-multipart | 0.0.31 | [PyPI](https://pypi.org/project/python-multipart/0.0.31/) |
| referencing | 0.37.0 | [PyPI](https://pypi.org/project/referencing/0.37.0/) |
| rpds-py | 2026.6.3 | [PyPI](https://pypi.org/project/rpds-py/2026.6.3/) |
| sse-starlette | 3.4.4 | [PyPI](https://pypi.org/project/sse-starlette/3.4.4/) |
| starlette | 1.3.1 | [PyPI](https://pypi.org/project/starlette/1.3.1/) |
| typing-inspection | 0.4.2 | [PyPI](https://pypi.org/project/typing-inspection/0.4.2/) |
| typing_extensions | 4.16.0 | [PyPI](https://pypi.org/project/typing_extensions/4.16.0/) |
| uvicorn | 0.46.0 | [PyPI](https://pypi.org/project/uvicorn/0.46.0/) |
| websockets | 17.4 | [PyPI](https://pypi.org/project/websockets/17.4/) |
| fastapi | 0.136.1 | [PyPI](https://pypi.org/project/fastapi/0.136.1/) |
| annotated-doc | 0.0.7 | [PyPI](https://pypi.org/project/annotated-doc/0.0.7/) |
| numpy | 2.5.0 | [PyPI](https://pypi.org/project/numpy/2.5.0/) |
| scipy | 1.18.1 | [PyPI](https://pypi.org/project/scipy/1.18.1/) |
| sympy | 1.14.0 | [PyPI](https://pypi.org/project/sympy/1.14.0/) |
| mpmath | 1.3.0 | [PyPI](https://pypi.org/project/mpmath/1.3.0/) |
| soundfile | 0.14.0 | [PyPI](https://pypi.org/project/soundfile/0.14.0/) |

## Flutter and Dart packages

Their notices are compiled into the editor, in
`Contents/Resources/Editor.app/Contents/Frameworks/App.framework/Resources/flutter_assets/NOTICES.Z`
(gzip).
