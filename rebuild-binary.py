#!/usr/bin/env python3
"""Rebuild the prepared oriel.exe from a stock Oriel 0.2.10 (x64) binary.

Three sites, all byte-checked, so a different version fails loudly instead of
producing a broken file:

  A. 0x4c6207  leave the licence evaluation early through the built-in
               "development copy" arm (no Polar call, no trial clock):
                 0F 84 C2 01 00 00  je 0x4c63cf   ->   90 E9 C2 01 00 00  nop ; jmp
  B. 0x4c6736  store the state byte as 0xff (active) whatever the evaluation said:
                 44 88 79 02  mov [rcx+2],r15b    ->   C6 41 02 FF  mov byte [rcx+2],0xff
  C. 0x4c673f  force the "ok" continuation and drop the now-stale compare:
                 41 80 FF FF  cmp r15b,0xff        ->   41 B7 FF     mov r15b,0xff
                 0F 85 A7 00 00 00  jne 0x4c67f0   ->   90 x7        nop

Usage: python3 rebuild-binary.py <stock-oriel.exe> [out.exe]
"""
import sys

SITES = [
    (0x4c5607, '0f84c2010000', '90e9c2010000'),
    (0x4c6736 - 0xc00, '44887902', 'c64102ff'),
    (0x4c673f - 0xc00, '4180ffff0f85a7000000', '41b7ff' + '90' * 7),
]

def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    src = sys.argv[1]
    dst = sys.argv[2] if len(sys.argv) > 2 else src.replace('.exe', '-prepared.exe')
    d = bytearray(open(src, 'rb').read())
    for off, orig, new in SITES:
        cur = d[off:off + len(orig) // 2].hex()
        if cur == new:
            print('already prepared:', hex(off))
            continue
        if cur != orig:
            sys.exit('unexpected bytes at 0x%X: %s %s (wrong version?)' % (off, cur, orig))
        d[off:off + len(orig) // 2] = bytes.fromhex(new)
        print('prepared:', hex(off))
    open(dst, 'wb').write(d)
    print('->', dst)

main()
