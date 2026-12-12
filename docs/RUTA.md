# Ruta de aprendizaje: de un SoC RISC-V a un transactor de emulación

Esta guía te lleva **paso a paso**: qué comando correr, qué debes ver, qué mirar en el código y qué
ejercicio hacer. Los comandos de las etapas 0, 1, 2, 4 y 5 los verifiqué (Ubuntu 24.04 con Python 3.12);
la etapa 3 necesita compilar Spike y no la incluí en el script de verificación.

> **Cómo usarla:** no leas de corrido. En cada etapa corre el comando, mira la salida, abre el archivo
> indicado, haz el ejercicio, y solo entonces pasa a la siguiente.

Convención: `~/risc_v_exercise` es la carpeta donde viven los repos (dentro de Linux, no en `/mnt/c`).

---

## Etapa 0. Entorno (una sola vez)

```bash
git clone https://github.com/hackko/soc-emu-lab
cd soc-emu-lab
bash scripts/setup.sh          # instala herramientas, clona los 4 repos, crea el entorno de Python
bash scripts/check_all.sh      # debe terminar con: ALL STAGES OK
```

Si `check_all.sh` imprime `ALL STAGES OK`, todo funciona. Si no, mira el archivo de log que indica.

**Herramientas y para qué sirven**

| Herramienta | Para qué |
| --- | --- |
| `verilator` | Convierte Verilog/SystemVerilog a C++ y lo simula rápido; también revisa el código (`lint`) |
| `iverilog` (Icarus) | Otro simulador, usado con cocotb |
| `riscv64-unknown-elf-gcc` / `clang` | Compilan el programa que corre el core RISC-V |
| `cocotb`, `pyuvm` | Testbench en Python; UVM en Python |
| `gtkwave` | Ver formas de onda |

---

## Etapa 1. Un SoC mínimo y su bus (`riscv-basic-soc`)

**Objetivo:** entender cómo un core pide datos a la memoria (el handshake `mem_valid` / `mem_ready`).

```bash
cd ~/risc_v_exercise/riscv-basic-soc
make run
```
Debes ver `Hello from RISC-V!`, `fib(30) = 832040` y al final `program exited with code 0 after 15573 cycles`.

**Mira el código**
1. Abre `rtl/basic_soc.sv`. Localiza el core (`picorv32 ... cpu`), la RAM (`ram`), el decodificador de direcciones
   (`is_ram`, `is_uart`...) y el bloque que contesta (`mem_ready <= 1`).
2. Abre `sw/apps/hello.c`: es el programa que corre dentro del chip.

**Ejercicio 1.1:** cambia `n = 30` por `n = 20` en `hello.c`, corre `make run` y comprueba que `fib` cambia y los ciclos bajan.

### Etapa 1b. El respondedor de memoria (transactor)

**Objetivo:** entender un transactor que **contesta** (el chip pide, el transactor responde con una latencia).

```bash
make run-xtor LAT=1        # igual que el SoC original: 15573 ciclos
make run-xtor LAT=8        # memoria de 8 ciclos: 36905 ciclos
make run-xtor LAT=4 JIT=3 SIMARGS=+xtrace    # latencia 4..7, imprime los primeros accesos
```

**Mira el código:** `rtl/mem_responder_xtor.sv`. Busca (1) la FSM con `busy` y `cnt`, (2) la tarea `do_access()`,
(3) los contadores `n_req`, `wait_total`, `lat_max`.

**Qué debes entender**
- El core es *en orden*: espera cada acceso, así que la latencia se suma al tiempo (CPI de 5.5 a 15.6 con LAT=8).
- `LAT=1` reproduce el SoC original: así se comprueba que el transactor no cambia el comportamiento base.

**Ejercicios**
- 1b.1: predice los ciclos con `LAT=16` (yo medí 61121) y verifica.
- 1b.2: con `LAT=8` hay 3109 accesos a RAM y con `LAT=4` hay 3091. ¿Por qué? Compara las trazas.
- 1b.3: añade al transactor un contador de **escrituras** (`n_store`) y muéstralo en `sim/tb.cpp`.
- 1b.4: haz que **solo las instrucciones** (`mem_instr`) tengan latencia, y los datos no. ¿Cuánto cambia el tiempo?

---

## Etapa 2. Un acelerador pequeño y su modelo de referencia (`mini-npu`)

**Objetivo:** ver un sistema completo: firmware que agenda trabajos, un tile de cómputo y un chequeo contra NumPy.

```bash
cd ~/risc_v_exercise/mini-npu
make test
```
Debe terminar con `29/29 jobs passed` y `REGRESSION PASSED`. Fíjate en la línea
`Tile busy ... (8.9%): the rest is the scheduler copying data`: **mover datos cuesta más que calcular**.

**Mira:** `docs/COMO_FUNCIONA.md` (explicación con diagramas, en español) y `tests/run_tests.py` (generador + modelo de referencia).

**Ejercicio 2.1:** corre `python3 tests/run_tests.py --random 60 --seed 42 --submit-interval 1` y compara el uso del tile.

---

## Etapa 3 (opcional). Pruebas oficiales contra un modelo de referencia (`riscv-verilator-tests`)

Necesita Spike (se compila una vez, ~10 min).

```bash
cd ~/risc_v_exercise/riscv-verilator-tests
bash scripts/setup_ubuntu.sh
make test
```
Compara cada instrucción ejecutada por el RTL con Spike. Lee `docs/GUIA.md`, sección 8 (cómo depurar el caso `fence`).

---

## Etapa 4. Un transactor desde cero (`uvm-to-emulation/tutorial`)

**Objetivo:** construir y romper un transactor de entrada y un tracker.

```bash
cd ~/risc_v_exercise/uvm-to-emulation
source ../.venv/bin/activate
make tutorial                    # TUTORIAL: PASS
TRACE=1 python3 tutorial/run_tutorial.py 3 1    # ver los registros del tracker
```

Lee `docs/TUTORIAL_TRANSACTOR.md` (en español) mientras abres `tutorial/drv_xtor.sv`, `tutorial/mon_xtor.sv`
y `tutorial/test_tutorial.py`.

**Rómpelo a propósito** (uno por uno; restaura con `git checkout tutorial/`):

| Cambio | Resultado esperado |
| --- | --- |
| en `drv_xtor.sv`: `mem[rd][7:0]` → `mem[rd][11:4]` | FAIL: INTENCION y DATOS |
| en `dut.sv`: `+ 8'd1` → `+ 8'd2` | FAIL: solo DATOS |
| ignorar el gap en `drv_xtor.sv` | FAIL: GAP |

Y prueba la trampa del tracker: `python3 tutorial/run_tutorial.py 200 1` falla por overflow (200 transacciones generan ~400 registros y el FIFO guarda 64).

---

## Etapa 5. UVM en simulación y en emulación (`uvm-to-emulation`)

**Objetivo:** ver que el mismo test corre en dos sabores y qué cambia entre ellos.

```bash
make test           # lint + empaquetado + 4 tests (sim y emu): todo PASS
make bugs           # mismos tests con bugs inyectados: deben fallar (salvo el de 40 transacciones, a propósito)
make experiments    # ~1 min; reescribe docs/EXPERIMENTOS.md con números reales
```

**Lee en este orden:** `docs/GUIA.md` → compara `sim/pin_agent.py` con `emu/xtor_agent.py` (son el mismo agent en dos versiones) →
`common/txn.py` (cómo se empaqueta una transacción en bits) → `emu/bridge.py` (el enlace software↔hardware).

**Números que debes poder explicar** (de `docs/EXPERIMENTOS.md`): 596 puntos de sincronía en simulación contra 23 en emulación;
un bug que un test de 40 transacciones no ve y uno de 500 sí; un bug de empaquetado que solo detecta el chequeo de intención.

---

## Etapa 6. Desarrolla el tuyo: un respondedor de memoria con varias peticiones en vuelo

Ahora aplicas todo. Este es un proyecto guiado; **no está hecho**, lo construyes tú.

**Especificación:** un módulo que acepta hasta 4 peticiones antes de responder (cola), cada una con un `id`,
latencia configurable por petición, y respuestas **en orden**.

### El ciclo de trabajo (repítelo en cada hito)

```bash
mkdir -p ~/risc_v_exercise/mi-respondedor && cd ~/risc_v_exercise/mi-respondedor
git init
# 1) escribe el test PRIMERO (qué debe pasar), 2) escribe el RTL, 3) revisa, 4) corre, 5) rompe, 6) guarda
verilator --lint-only -Wall --top-module mi_modulo rtl/mi_modulo.sv     # revisión estática
python3 run_test.py                                                     # tu prueba (cocotb + iverilog)
git add -A && git commit -m "hito 1: ..."                               # guarda cada hito que pasa
```

**Hitos**
1. **Un solo pedido.** Acepta una petición, espera N ciclos y responde. Test: 10 peticiones, todas con respuesta correcta.
   *Base:* `mem_responder_xtor.sv`.
2. **Cola de 4.** Acepta varias seguidas; baja `ready` cuando está llena. Test: ráfaga de 20 peticiones sin perder ninguna.
3. **Identificadores.** La respuesta lleva el `id` de su petición. Test: comprobar que `id` de respuesta = `id` de petición.
4. **Tracker.** Registro con marca de tiempo, `level` y `overflow` pegajoso. Test: drenar y comparar con lo enviado.
5. **Rompe cada pieza.** Inyecta 3 bugs (pierde una petición cuando la cola está llena; responde con `id` equivocado;
   latencia ignorada). Cada uno debe ser detectado por **un chequeo distinto**. Si un bug pasa sin detectarse,
   te falta un chequeo.
6. **Sabor de simulación y de emulación.** Mismo test, driver por pines y driver por mensajes (como en la Etapa 5).

### Reglas para no atascarte
- Un hito a la vez; no avances con un test rojo.
- Cuando algo falle, mira primero el **mensaje de error** (cuál chequeo falló te dice quién tiene la culpa).
- Imprime un trazado corto (como `+xtrace`) antes de abrir las ondas.
- Guarda con `git commit` cada vez que pase un hito: así puedes volver atrás.

---

## Glosario rápido

| Término | Significado |
| --- | --- |
| *DUT* | Diseño bajo prueba |
| *handshake* | Cuando `valid` y `ready` coinciden en un flanco, la transferencia ocurre |
| *transactor* | Hardware que traduce mensajes de software a un protocolo (o responde a él) |
| *tracker* | Monitor en hardware que guarda registros con marca de tiempo |
| *golden model* | Modelo de referencia que dice cuál es el resultado correcto |
| *backdoor* | Cargar o leer la memoria directamente, sin usar el protocolo |
| *lint* | Revisión estática del código, sin simularlo |
| *CPI* | Ciclos por instrucción |
