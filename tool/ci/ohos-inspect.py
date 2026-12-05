#!/usr/bin/env python3
"""Verify unsigned OHOS ZIP structure, source identity and paired HAP payloads."""

import hashlib
import io
import json
import os
from pathlib import Path
import stat
import struct
import sys
import zipfile

MAX_PACKAGE = 512 * 1024 * 1024
MAX_DECODED = 1024 * 1024 * 1024


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def unique_json(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate JSON property: {key}")
        result[key] = value
    return result


def json_document(data):
    require(0 < len(data) <= 2 * 1024 * 1024, "Invalid JSON metadata size")
    return json.loads(data, object_pairs_hook=unique_json)


def plain_zip(data, archive):
    # OHOS signing inserts bytes before the central directory. Require an
    # ordinary contiguous ZIP, including validated optional data descriptors.
    cursor = 0
    for item in sorted(archive.infolist(), key=lambda entry: entry.header_offset):
        require(item.header_offset == cursor, "Non-ZIP or signing bytes before a member")
        header = struct.unpack_from("<4s5H3I2H", data, cursor)
        require(header[0] == b"PK\x03\x04" and header[2] == item.flag_bits
                and header[3] == item.compress_type, "ZIP local header mismatch")
        name = data[cursor + 30:cursor + 30 + header[9]]
        require(name.decode("utf-8" if header[2] & 0x800 else "cp437") == item.filename,
                "ZIP local member name mismatch")
        cursor += 30 + header[9] + header[10] + item.compress_size
        if header[2] & 8:
            require(header[6] in (0, item.CRC)
                    and header[7] in (0, item.compress_size)
                    and header[8] in (0, item.file_size), "ZIP descriptor header mismatch")
            if data[cursor:cursor + 4] == b"PK\x07\x08":
                cursor += 4
            descriptor = struct.unpack_from("<III", data, cursor)
            require(descriptor == (item.CRC, item.compress_size, item.file_size),
                    "ZIP data descriptor mismatch")
            cursor += 12
        else:
            require(header[6:9] == (item.CRC, item.compress_size, item.file_size),
                    "ZIP local CRC/length mismatch")
    require(cursor == archive.start_dir, "Signing block or gap before ZIP directory")
    end = data.rfind(b"PK\x05\x06", max(0, len(data) - 65557))
    require(end >= 0 and end + 22 <= len(data), "Missing ZIP end record")
    record = struct.unpack_from("<4s4H2IH", data, end)
    require(record[1] == record[2] == 0 and record[3] == record[4] == len(archive.infolist()),
            "Multipart or inconsistent ZIP directory")
    require(record[6] == archive.start_dir and record[6] + record[5] == end,
            "Unexpected bytes after ZIP directory")
    require(end + 22 + record[7] == len(data), "Unexpected ZIP trailer")


def members(data):
    require(0 < len(data) <= MAX_PACKAGE, "Package exceeds size limit")
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        entries = archive.infolist()
        require(0 < len(entries) <= 20000, "Invalid archive entry count")
        plain_zip(data, archive)
        files, seen, spellings = {}, set(), {}
        total = 0
        for entry in entries:
            name = entry.filename.rstrip("/") if entry.is_dir() else entry.filename
            require(name and entry.filename == entry.orig_filename
                    and not any(part in ("", ".", "..") for part in name.split("/"))
                    and not any(char in name for char in ("\\", ":"))
                    and all(ord(char) >= 32 and ord(char) != 127 for char in name),
                    f"Unsafe ZIP path: {entry.filename!r}")
            require(name.casefold() not in seen, f"Duplicate ZIP path: {name}")
            seen.add(name.casefold())
            pieces = name.split("/")
            for count in range(1, len(pieces) + 1):
                prefix = "/".join(pieces[:count])
                require(spellings.setdefault(prefix.casefold(), prefix) == prefix,
                        f"Case-colliding ZIP path: {name}")
            mode = stat.S_IFMT(entry.external_attr >> 16)
            require(mode in (0, stat.S_IFDIR if entry.is_dir() else stat.S_IFREG)
                    and not entry.flag_bits & 1, f"Linked, special or encrypted entry: {name}")
            total += entry.file_size
            require(entry.file_size <= MAX_PACKAGE and total <= MAX_DECODED,
                    "Decoded ZIP payload exceeds size limit")
            content = archive.read(entry)  # Includes CRC verification.
            require(len(content) == entry.file_size, f"Truncated entry: {name}")
            if not entry.is_dir():
                files[name] = content
        folded_files = {name.casefold() for name in files}
        for name in files:
            pieces = name.casefold().split("/")
            require(not any("/".join(pieces[:i]) in folded_files for i in range(1, len(pieces))),
                    f"File/directory collision: {name}")
        return files


def check_pack(pack, expected):
    summary = pack["summary"]
    app = summary["app"]
    require(app["bundleName"] == expected["bundleName"]
            and app["version"]["name"] == expected["versionName"]
            and type(app["version"]["code"]) is int
            and app["version"]["code"] == expected["versionCode"], "pack.info identity mismatch")
    modules = summary["modules"]
    require(len(modules) == 1
            and modules[0]["distro"]["moduleName"] == "entry"
            and modules[0]["distro"]["moduleType"] == "entry", "Unexpected packed modules")
    packages = pack["packages"]
    require(len(packages) == 1 and packages[0]["name"] == "entry-default"
            and packages[0]["moduleType"] == "entry", "Unexpected packed package list")


def inspect_hap(data, expected, require_pack=False):
    files = members(data)
    document = json_document(files["module.json"])
    app, module = document["app"], document["module"]
    require(all(app.get(key) == value for key, value in expected.items())
            and type(app.get("versionCode")) is int, "Compiled source identity mismatch")
    require(module["name"] == module["type"] == "entry"
            and module.get("deliveryWithInstall") is True
            and module.get("installationFree") is False
            and app.get("debug") is not True and module.get("debug") is not True,
            "Unexpected entry module or debug payload")
    require(not any(name.lower().endswith((".hap", ".app", ".hsp")) for name in files),
            "Nested module package inside HAP")
    abis = {name.split("/")[1] for name in files if name.startswith("libs/") and name.count("/") >= 2}
    require(abis == {"arm64-v8a"}, f"Unexpected ABI set: {abis}")
    for library in ("libflutter.so", "libapp.so"):
        require(f"libs/arm64-v8a/{library}" in files, f"Missing {library}")
    for name, content in files.items():
        if name.startswith("libs/") and name.endswith(".so"):
            require(len(content) >= 64 and content[:7] == b"\x7fELF\x02\x01\x01"
                    and int.from_bytes(content[16:18], "little") == 3
                    and int.from_bytes(content[18:20], "little") == 183,
                    f"Not an AArch64 ELF shared library: {name}")
    pack = None
    if require_pack or "pack.info" in files:
        pack = json_document(files["pack.info"])
        check_pack(pack, expected)
    payload = {name: [len(content), sha(content)] for name, content in files.items() if name != "pack.info"}
    return payload, pack


def main():
    require(os.environ.get("GITHUB_ACTIONS") == "true"
            and os.environ.get("RUNNER_ENVIRONMENT") == "github-hosted",
            "OHOS package inspection runs only on GitHub-hosted runners")
    hap_path, app_path, identity_path, report_path = map(Path, sys.argv[1:])
    expected = json_document(identity_path.read_bytes())
    for path in (hap_path, app_path):
        require(path.is_file() and not path.is_symlink() and 0 < path.stat().st_size <= MAX_PACKAGE,
                f"Missing, linked, empty or oversized package: {path}")
    hap_data, app_data = hap_path.read_bytes(), app_path.read_bytes()
    standalone, _ = inspect_hap(hap_data, expected)
    app_files = members(app_data)
    haps = [name for name in app_files if name.lower().endswith((".hap", ".hsp"))]
    require(len(haps) == 1 and haps[0].endswith(".hap") and "/" not in haps[0],
            "APP must contain one root HAP and no HSP")
    require(set(app_files) <= {haps[0], "pack.info", "pack.res", "pac.json"},
            "Unexpected APP root payload")
    pack = json_document(app_files["pack.info"])
    check_pack(pack, expected)
    if "pack.res" in app_files:
        require(0 < len(app_files["pack.res"]) <= 16 * 1024 * 1024, "Invalid pack.res size")
    if "pac.json" in app_files:
        json_document(app_files["pac.json"])
    embedded, embedded_pack = inspect_hap(app_files[haps[0]], expected, require_pack=True)
    require(pack == embedded_pack, "Embedded and outer pack.info differ")
    require(standalone == embedded, "Standalone and embedded HAP payloads differ")
    encoded = json.dumps(standalone, sort_keys=True, separators=(",", ":")).encode()
    report = {"schema": 1, **expected, "abi": "arm64-v8a", "appEntry": haps[0],
              "hapSha256": sha(hap_data), "appSha256": sha(app_data),
              "payloadSha256": sha(encoded), "payloadMembers": len(standalone),
              "unsignedZipLayout": True}
    report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("Verified unsigned ARM64 HAP/APP pair and source bundle/version")


if __name__ == "__main__":
    main()
