"""Refresh the checked-in game font using HarfBuzz's native subset API (developer tool only)."""
import argparse
import ctypes as c
from ctypes.util import find_library
import hashlib
import os
from pathlib import Path

GAME = Path(__file__).resolve().parents[2] / 'game'
SOURCE = GAME / 'web/NotoSansSC-Bold.otf'
TARGET = GAME / 'web/VoidfireSC.otf'
SOURCE_SHA = 'c6cb5a93abaa9edc8ee7463b7ebb7f42d618d40e6ed2f7a5371c97b0b64767c0'


def subset(lib, text):
    # All handles below live only through this short, single-font invocation.
    ptr = c.c_void_p
    uint = c.c_uint
    if lib:
        folder = Path(lib).resolve(strict=True)
        if os.name == 'nt':
            search = os.add_dll_directory(str(folder))
        base = c.CDLL(str(folder / 'harfbuzz.dll'))
        sub = c.CDLL(str(folder / 'harfbuzz-subset.dll'))
    else:
        base = c.CDLL(find_library('harfbuzz') or 'harfbuzz.dll')
        sub = c.CDLL(find_library('harfbuzz-subset') or 'harfbuzz-subset.dll')

    def bind(dll, name, result, *args):
        fn = getattr(dll, 'hb_' + name)
        fn.argtypes, fn.restype = args, result
        return fn

    blob = bind(base, 'blob_create_from_file_or_fail', ptr, c.c_char_p)(bytes(SOURCE))
    if not blob:
        raise ValueError('Cannot open font')
    face = bind(base, 'face_create', ptr, ptr, uint)(blob, 0)
    options = bind(sub, 'subset_input_create_or_fail', ptr)()
    chars = bind(sub, 'subset_input_unicode_set', ptr, ptr)(options)
    add = bind(base, 'set_add', None, ptr, uint)
    for code in sorted(text):
        add(chars, code)
    result = bind(sub, 'subset_or_fail', ptr, ptr, ptr)(face, options)
    if not result:
        raise ValueError('Cannot subset font')
    output = bind(base, 'face_reference_blob', ptr, ptr)(result)
    size = uint()
    data = bind(base, 'blob_get_data', ptr, ptr, c.POINTER(uint))(output, c.byref(size))
    payload = c.string_at(data, size.value)
    if not payload.startswith(b'OTTO'):
        raise ValueError('Unexpected font format')
    print('HarfBuzz', bind(base, 'version_string', c.c_char_p)().decode(), len(text), 'characters', len(payload), 'bytes')
    return payload


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dll-dir', help='Location of harfbuzz.dll and harfbuzz-subset.dll on Windows')
    args = parser.parse_args()
    if hashlib.sha256(SOURCE.read_bytes()).hexdigest() != SOURCE_SHA:
        raise ValueError('Check font source and licensing before changing the subset')
    # Keep printable ASCII for runtime numbers, version labels and key combinations.
    text = set(range(32, 127))
    for path in GAME.rglob('*.gd'):
        if path.relative_to(GAME).parts[0] not in ('test', '.godot', 'baked'):
            text.update(ord(ch) for ch in path.read_text(encoding='utf-8') if ord(ch) >= 32)
    TARGET.write_bytes(subset(args.dll_dir, text))
