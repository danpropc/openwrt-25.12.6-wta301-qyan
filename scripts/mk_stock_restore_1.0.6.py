#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Assemble a U-Boot p21c compact TPIMG restore image (16,908,288 bytes)
from the verified local stock 1.0.6 MTD backup, keeping U-Boot p21c intact.

Layout expected by p21c Web Recovery (POST /upload -> POST /result):
  0x000000..0x020000  (131,072 B)    Slot A tphdr (from mtd8_firmware.bin)
  0x020000..0x420000  (4,194,304 B)  Slot A kernel (mtd5_kernel.bin)
  0x420000..0x1020000 (12,582,912 B) Slot A rootfs (mtd6_rootfs.bin)
"""
import argparse
import hashlib
import os
import struct
import sys

UBOOT_P21C_MD5 = "d0ada9f76e4f1aba9b96a559a5220cee"


def main():
    ap = argparse.ArgumentParser(description="Build stock 1.0.6 compact restore image for U-Boot p21c")
    ap.add_argument("--backup-dir", default=r"A:\ROMs\backup_wta301_1.0.6",
                    help="Directory containing verified mtd8_firmware.bin, mtd5_kernel.bin, mtd6_rootfs.bin")
    ap.add_argument("--out", default=r"A:\ROMs\images\wta301-stock-1.0.6-restore.bin",
                    help="Output compact TPIMG path")
    args = ap.parse_args()

    fw_path = os.path.join(args.backup_dir, "mtd8_firmware.bin")
    kn_path = os.path.join(args.backup_dir, "mtd5_kernel.bin")
    rf_path = os.path.join(args.backup_dir, "mtd6_rootfs.bin")

    for p in (fw_path, kn_path, rf_path):
        if not os.path.isfile(p):
            sys.exit(f"ERROR: Missing required backup file: {p}")

    with open(fw_path, "rb") as f:
        hdr = bytearray(f.read(0x20000))
    kernel = open(kn_path, "rb").read()
    rootfs = open(rf_path, "rb").read()

    if len(hdr) != 0x20000 or hdr[0:8].hex() != "0000010055aa9dd1":
        sys.exit("ERROR: Invalid Slot A TP header in mtd8_firmware.bin")
    if len(kernel) != 0x400000 or kernel[0:4].hex() != "d00dfeed":
        sys.exit(f"ERROR: Invalid kernel (size={len(kernel)}, magic={kernel[0:4].hex()})")
    if len(rootfs) != 0xC00000 or rootfs[0:4] != b"hsqs":
        sys.exit(f"ERROR: Invalid rootfs (size={len(rootfs)}, magic={rootfs[0:4]!r})")

    ub_off, ub_len, th_off, th_len, k_off, k_len, r_off, r_len = struct.unpack(">8I", hdr[0x48:0x68])
    if (ub_off, ub_len, th_off, th_len, k_off, k_len, r_off, r_len) != (
        0x4700000, 0x40000, 0x4800000, 0x20000, 0x4880000, 0x400000, 0x4FC0000, 0xC00000
    ):
        sys.exit("ERROR: Unexpected Slot A geometry in tphdr")

    kr_md5 = hashlib.md5(kernel + rootfs).digest()
    hdr[0x90:0xA0] = bytes.fromhex(UBOOT_P21C_MD5)
    hdr[0xA0:0xB0] = kr_md5

    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    blob = bytes(hdr) + kernel + rootfs
    with open(args.out, "wb") as f:
        f.write(blob)

    print(f"Created : {args.out}")
    print(f"Size    : {len(blob)} bytes (expect 16908288)")
    print(f"+0x90   : {hdr[0x90:0xA0].hex()} (U-Boot p21c)")
    print(f"+0xa0   : {kr_md5.hex()} (kernel||rootfs)")
    print(f"File MD5: {hashlib.md5(blob).hexdigest()}")


if __name__ == "__main__":
    main()
