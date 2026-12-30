# Third-party licenses

TAPE Circuit Lab is released under the [GNU GPL, version 3](../LICENSE). The
components below keep their own licenses. Versions and terms were read from the
installed package metadata on 2026-12-23; this is a technical inventory, not
legal advice.

## Not distributed with the project

- **ngspice 47** runs as a separate program installed by the user. Mostly
  Modified BSD, with some files under LGPL, GPLv2 or newer and MIT.
- **Manufacturer datasheets** belong to their manufacturers. The PDFs are kept
  out of Git; only the [index with links](datasheets/INDEX.md) is published.

## Python packages copied into the built app

| License | Packages |
|---|---|
| MIT / MIT-0 | annotated-doc, annotated-types, anyio, attrs, cffi, fastapi, h11, httpx-sse, iniconfig, jsonschema, jsonschema-specifications, mcp, pip, pluggy, pydantic, pydantic-core, pydantic-settings, PyJWT, pytest, referencing, rpds-py, typing-inspection |
| BSD | click, httpcore, httpx, idna, mpmath, pycparser, Pygments, python-dotenv, scipy, soundfile, sse-starlette, starlette, sympy, uvicorn, websockets |
| BSD and other permissive terms | numpy |
| Apache-2.0 or BSD | cryptography, packaging |
| Apache-2.0 | python-multipart |
| PSF-2.0 | typing_extensions |
| MPL-2.0 | certifi |
| LGPL and BSD | libsndfile and its codecs, shipped inside soundfile; see [the notices](THIRD_PARTY_NOTICES.md) |

## Flutter packages

Flutter and the Dart packages in `frontend/pubspec.lock` use BSD, MIT or
Apache-2.0 terms.

## Before distributing a built app

The build copies `LICENSE`, this file, `THIRD_PARTY_NOTICES.md` and the
`licenses` folder into the app; the bundled packages keep their own license
files. Make the matching source available with every distributed build.
