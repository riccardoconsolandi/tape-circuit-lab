# Third-party licenses

TAPE Circuit Lab is released under the [GNU GPL, version 3](../LICENSE).
The bundled runtime and wheels retain their own licenses. The versions,
sources and license locations are recorded in [the notices](THIRD_PARTY_NOTICES.md).

The build includes the CPython and ngspice notices, licenses for their bundled
dependencies, the wheel metadata and the Flutter editor's compiled notices.
The ngspice executable uses Modified BSD and other upstream terms. XSPICE is
largely public domain, with GPL-2.0-or-later code in `table.cm`. The ngspice
notice identifies the LGPL, MIT and MPL code in its source tree.

Manufacturer datasheets belong to their manufacturers. The PDFs are kept out
of Git. See the [datasheet index](datasheets/INDEX.md).

## Before distributing a built app

Offer the complete corresponding source for the bundled GPL binaries with each
distributed build, including the XSPICE table model. Provide the exact builds'
sources, patches and build instructions as applicable. Include the
corresponding LGPL sources and meet the replacement or relinking terms where
applicable. The license texts and upstream URLs accompany the app. Preserve the
Flutter notices and the licenses shipped in the wheels, including the GCC
Runtime Library Exception.
