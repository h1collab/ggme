"""Check 16 KiB ELF load segments and bundle APK packaging config."""
import struct
import sys
import zipfile

with open(sys.argv[2], encoding="utf-8") as file:
    assert "PAGE_ALIGNMENT_16K" in file.read(), "Bundle config is missing PAGE_ALIGNMENT_16K"
with zipfile.ZipFile(sys.argv[1]) as bundle:
    libs = [name for name in bundle.namelist() if name.startswith("base/lib/") and name.endswith(".so")]
    assert libs, "Missing native libraries"
    for name in libs:
        raw = bundle.read(name)
        assert raw[:6] == b"\x7fELF\x02\x01", name
        offset, = struct.unpack_from("<Q", raw, 32)
        ent_size, count = struct.unpack_from("<HH", raw, 54)
        aligns = []
        for i in range(count):
            kind, _, file_off, vaddr, _, _, _, alignment = struct.unpack_from("<IIQQQQQQ", raw, offset + i * ent_size)
            if kind == 1:  # PT_LOAD
                assert alignment >= 16384 and (file_off - vaddr) % 16384 == 0, (name, alignment)
                aligns.append(alignment)
        assert aligns, name
        print(f"16 KiB ELF PASS: {name} ({min(aligns)} bytes)")
