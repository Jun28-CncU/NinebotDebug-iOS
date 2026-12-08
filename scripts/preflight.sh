#!/bin/sh
# 出包前预检：编译加密工具 → 校验所有固件 → 检查清单/版本
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
CC=${CC:-cc}
command -v "$CC" >/dev/null 2>&1 || CC=clang
"$CC" -O2 -o /tmp/tea_encrypt scripts/tea_encrypt.c
python3 scripts/preflight.py /tmp/tea_encrypt
