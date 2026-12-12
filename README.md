# soc-emu-lab

A hands-on learning path that links four small, runnable projects about **how a RISC-V SoC is
built, verified, and moved from simulation to emulation**. Everything runs on a laptop with open-source tools
(Ubuntu 24.04 or WSL2 on Windows 11).

| Stage | Repo | What you learn |
| --- | --- | --- |
| 1 | [riscv-basic-soc](https://github.com/hackko/riscv-basic-soc) | A core + RAM + peripherals; the bus handshake; a **memory responder transactor** with configurable latency (`make run-xtor`) |
| 2 | [mini-npu](https://github.com/hackko/mini-npu) | A scheduler core + compute tile + host queues; golden-model checking; why memory movement dominates |
| 3 | [riscv-verilator-tests](https://github.com/hackko/riscv-verilator-tests) | Official ISA tests on RTL vs a reference model, instruction by instruction |
| 4 | [uvm-to-emulation](https://github.com/hackko/uvm-to-emulation) | The same UVM testbench in a *simulation* flavour (pins) and an *emulation* flavour (transactors); a minimal transactor you can build yourself |

## Quick start

```bash
git clone https://github.com/hackko/soc-emu-lab && cd soc-emu-lab
bash scripts/setup.sh        # installs tools, clones the repos into ~/risc_v_exercise
bash scripts/check_all.sh    # runs the main command of each stage and prints PASS/FAIL
```

## The path (Spanish, step by step, with every command)

**[docs/RUTA.md](docs/RUTA.md)**: what to run, what to look for, exercises, and a guided workflow for developing
your own transactor.

## Files

| File | What it is |
| --- | --- |
| `docs/RUTA.md` | The step-by-step learning path |
| `scripts/setup.sh` | Installs packages and clones the repos (safe to re-run) |
| `scripts/check_all.sh` | Runs each stage's main command and checks the expected result |
