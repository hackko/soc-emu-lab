#!/usr/bin/env bash
# Runs the main command of each stage and checks a known result. Prints a PASS/FAIL table.
#   ROOT=<folder with the repos>  (default ~/risc_v_exercise)    VENV=<venv folder>  (default $ROOT/.venv)
ROOT="${ROOT:-$HOME/risc_v_exercise}"
VENV="${VENV:-$ROOT/.venv}"
export PATH="$VENV/bin:$PATH"
LOG="$(mktemp -d)"
fail=0

step() {            # step <name> <repo> <expected text> <command...>
    local name="$1" repo="$2" want="$3"; shift 3
    printf "%-46s" "$name"
    if (cd "$ROOT/$repo" && "$@") >"$LOG/out.txt" 2>&1 && grep -q -- "$want" "$LOG/out.txt"; then
        echo "PASS"
    else
        echo "FAIL   (see $LOG/${name// /_}.txt)"; cp "$LOG/out.txt" "$LOG/${name// /_}.txt"; fail=1
    fi
}

step "1a riscv-basic-soc: make run"          riscv-basic-soc "exited with code 0 after 15573 cycles" make run
step "1b riscv-basic-soc: run-xtor LAT=8"    riscv-basic-soc "exited with code 0 after 36905 cycles" make run-xtor LAT=8
step "2  mini-npu: make test"                mini-npu        "REGRESSION PASSED" make test
step "4a uvm-to-emulation: make test"        uvm-to-emulation "emu EmuDirectedRawTest" make test
step "4b uvm-to-emulation: make tutorial"    uvm-to-emulation "TUTORIAL: PASS" make tutorial

[ $fail -eq 0 ] && echo "ALL STAGES OK" || echo "SOME STAGES FAILED"
exit $fail
