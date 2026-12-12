#!/usr/bin/env bash
# Installs the tools and clones the four repos into $ROOT (default ~/risc_v_exercise).
# Ubuntu 24.04 / WSL2. Safe to re-run.
set -euo pipefail
ROOT="${ROOT:-$HOME/risc_v_exercise}"

sudo apt update
sudo apt install -y git make python3-pip python3-venv python3-numpy \
    iverilog verilator clang lld llvm gcc-riscv64-unknown-elf gtkwave

mkdir -p "$ROOT"
for r in riscv-basic-soc mini-npu riscv-verilator-tests uvm-to-emulation; do
    if [ -d "$ROOT/$r/.git" ]; then echo "[setup] $r already cloned"
    else git clone "https://github.com/hackko/$r" "$ROOT/$r"; fi
done

# one Python virtual environment for the cocotb / pyuvm projects
if [ ! -d "$ROOT/.venv" ]; then python3 -m venv "$ROOT/.venv"; fi
"$ROOT/.venv/bin/pip" install -q -r "$ROOT/uvm-to-emulation/requirements.txt" numpy   # numpy: used by mini-npu checker

echo "[setup] done. Next: bash scripts/check_all.sh   (venv: $ROOT/.venv)"
