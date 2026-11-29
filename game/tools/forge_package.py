"""Validate a standalone, versioned Myrieme Forge package. Uses Python 3 only."""

import argparse
import hashlib
import json
from pathlib import Path
import re

SCHEMA_VERSION = 1
ID = re.compile(r"[a-z][a-z0-9_.-]{0,63}", re.ASCII)
SECTIONS = (
    "profile", "phonology", "grammar", "lexicon",
    "glyphAtlas", "audioManifest", "translationTemplates", "evolutionRules",
)


def checksum(package):
    body = {key: value for key, value in package.items() if key != "checksum"}
    encoded = json.dumps(body, sort_keys=True, ensure_ascii=False,
                         separators=(",", ":"), allow_nan=False).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def unique_keys(items):
    mapping = {}
    for key, value in items:
        if key in mapping:
            raise ValueError(f"Duplicate key: {key}")
        mapping[key] = value
    return mapping


def validate(package):
    if not isinstance(package, dict) or type(package.get("schemaVersion")) is not int:
        raise ValueError("Missing integer schemaVersion")
    if package["schemaVersion"] != SCHEMA_VERSION:
        raise ValueError("Unsupported Forge schemaVersion")
    for key in ("languageId", "familyId"):
        if not isinstance(package.get(key), str) or not ID.fullmatch(package[key]):
            raise ValueError(f"Invalid stable identifier: {key}")
    for key in ("engineVersion", "canonVersion"):
        if not isinstance(package.get(key), str) or not package[key].strip():
            raise ValueError(f"Missing version: {key}")
    if type(package.get("seed")) is not int or not -(2**63) <= package["seed"] < 2**63:
        raise ValueError("Seed must be a signed 64-bit integer")
    for key in SECTIONS:
        if not isinstance(package.get(key), dict):
            raise ValueError(f"Missing section object: {key}")
    if package.get("checksum") != checksum(package):
        raise ValueError("Package checksum mismatch")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    args = parser.parse_args()
    try:
        package = json.loads(args.package.read_text(encoding="utf-8"), object_pairs_hook=unique_keys)
        validate(package)
    except (OSError, ValueError, RecursionError) as error:
        parser.exit(1, f"Forge package invalid: {error}\n")
    print(f"Forge package valid: {package['languageId']}")


if __name__ == "__main__":
    main()
