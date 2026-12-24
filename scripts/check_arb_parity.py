"""Check ARB catalog parity between English and Italian message catalogs."""
import json
import pathlib
import sys


def _get_declared_placeholders(meta):
    """Return (names, types) from @key metadata, or None if malformed."""
    if not isinstance(meta, dict):
        return None
    ph = meta.get('placeholders')
    if ph is None:
        return set(), {}
    if not isinstance(ph, dict):
        return None
    names = set()
    types = {}
    for name, spec in ph.items():
        if not isinstance(name, str):
            return None
        if not isinstance(spec, dict):
            return None
        if 'type' in spec:
            t = spec['type']
            if not isinstance(t, str) or not t:
                return None
            types[name] = t
        else:
            types[name] = None
        names.add(name)
    return names, types


def check_catalogs(en, it):
    """Return a list of human-readable parity errors between two ARB catalogs."""
    errors = []

    if not isinstance(en, dict) or not isinstance(it, dict):
        errors.append("Both catalogs must be dicts")
        return errors

    en_meta_keys = {k for k in en if k.startswith('@') and not k.startswith('@@')}
    it_meta_keys = {k for k in it if k.startswith('@') and not k.startswith('@@')}

    en_msg_keys = {k for k in en if not k.startswith('@')}
    it_msg_keys = {k for k in it if not k.startswith('@')}
    if not en_msg_keys or not it_msg_keys:
        errors.append('Catalogs must contain messages')

    # Check that all non-@ message keys match
    for key in sorted(en_msg_keys - it_msg_keys):
        errors.append(f"Key '{key}' present in en but missing in it")
    for key in sorted(it_msg_keys - en_msg_keys):
        errors.append(f"Key '{key}' present in it but missing in en")

    # Check that all message values are nonempty strings
    for key in sorted(en_msg_keys & it_msg_keys):
        en_val = en[key]
        it_val = it[key]
        if not isinstance(en_val, str) or not en_val.strip():
            errors.append(f"Message '{key}' in en is not a nonempty string")
        if not isinstance(it_val, str) or not it_val.strip():
            errors.append(f"Message '{key}' in it is not a nonempty string")

    # Check that metadata @message keys are not orphaned
    for key in sorted(en_meta_keys):
        msg_key = key[1:]
        if msg_key not in en_msg_keys:
            errors.append(f"Metadata '{key}' in en is orphaned (no message '{msg_key}')")
    for key in sorted(it_meta_keys):
        msg_key = key[1:]
        if msg_key not in it_msg_keys:
            errors.append(f"Metadata '{key}' in it is orphaned (no message '{msg_key}')")

    # Check declared placeholder names and types match for each message
    for key in sorted(en_msg_keys & it_msg_keys):
        en_meta = en.get('@' + key, {})
        it_meta = it.get('@' + key, {})

        en_ph = _get_declared_placeholders(en_meta)
        it_ph = _get_declared_placeholders(it_meta)

        if en_ph is None:
            errors.append(f"Metadata for '{key}' in en has malformed placeholders")
            continue
        if it_ph is None:
            errors.append(f"Metadata for '{key}' in it has malformed placeholders")
            continue

        en_names, en_types = en_ph
        it_names, it_types = it_ph

        if en_names != it_names:
            errors.append(
                f"Placeholder names for '{key}' differ: "
                f"en={sorted(en_names)}, it={sorted(it_names)}"
            )
        else:
            for name in sorted(en_names):
                if en_types.get(name) != it_types.get(name):
                    errors.append(
                        f"Placeholder '{name}' type for '{key}' differs: "
                        f"en={en_types.get(name)}, it={it_types.get(name)}"
                    )

    return errors


def main():
    if len(sys.argv) >= 3:
        en_path = pathlib.Path(sys.argv[1])
        it_path = pathlib.Path(sys.argv[2])
    else:
        root = pathlib.Path(__file__).resolve().parents[1]
        en_path = root / 'frontend' / 'lib' / 'l10n' / 'app_en.arb'
        it_path = root / 'frontend' / 'lib' / 'l10n' / 'app_it.arb'

    try:
        en = json.loads(en_path.read_text(encoding='utf-8'))
    except (OSError, json.JSONDecodeError) as e:
        print(f"Error reading {en_path}: {e}", file=sys.stderr)
        sys.exit(1)

    try:
        it = json.loads(it_path.read_text(encoding='utf-8'))
    except (OSError, json.JSONDecodeError) as e:
        print(f"Error reading {it_path}: {e}", file=sys.stderr)
        sys.exit(1)

    errors = check_catalogs(en, it)

    if errors:
        for err in errors:
            print(err, file=sys.stderr)
        sys.exit(1)
    else:
        print("ARB catalogs are in parity.")


if __name__ == '__main__':
    main()
