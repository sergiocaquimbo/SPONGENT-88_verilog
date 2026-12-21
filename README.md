# SPONGENT-88 — Implementación hardware en Verilog

Implementación de la función hash ligera **SPONGENT-88 (88/80/8)** mediante una arquitectura serial con **datapath de 4 bits**, basada en el trabajo de Bogdanov et al. y en la especificación ISO/IEC 29192-5:2016.

El objetivo del proyecto es estudiar los compromisos entre área, potencia, latencia y frecuencia de operación de una arquitectura criptográfica ligera. La FPGA Artix-7 se utiliza como plataforma de validación y caracterización preliminar, con una futura migración a tecnología ASIC.

**Estado actual:** núcleo RTL completo, verificación funcional RTL y postsíntesis aprobadas, síntesis lógica y estimación de potencia postsíntesis con SAIF completadas. La implementación física, la medición experimental y la caracterización ASIC están pendientes.

## 1. Parámetros de SPONGENT-88

| Parámetro | Valor |
|---|---:|
| Longitud del hash (n) | 88 bits |
| Estado interno (b) | 88 bits |
| Rate (r) | 8 bits |
| Capacity (c) | 80 bits |
| Número de rondas (R) | 45 |
| Datapath de sustitución | 4 bits |
| Nibbles por ronda | 22 |
| Ciclos de procesamiento por ronda | 22 |
| Ciclos de procesamiento por permutación | 990 |
| Constante de ronda inicial | `6'h05` |
| Frecuencia objetivo de caracterización | 100 MHz |
| Período de reloj | 10 ns |

Los 990 ciclos corresponden al procesamiento de las 45 rondas; la latencia total de un hash incluye también el control, el padding, la absorción y la extracción de la salida.

## 2. Arquitectura implementada

La implementación se divide en cuatro etapas:

1. **Padding:** añade un bit `1` seguido de los ceros necesarios para completar bloques de 8 bits. Un mensaje alineado a byte requiere un bloque adicional `0x80`.
2. **Absorbing:** combina cada bloque de 8 bits con la parte menos significativa del estado mediante XOR y ejecuta una permutación completa.
3. **PRESENT-type permutation:** ejecuta 45 rondas mediante la incorporación de las constantes de ronda (AddCounter), la sustitución no lineal (S-box) y la permutación de bits (P-layer).
4. **Squeezing:** extrae 11 bloques de 8 bits para formar el hash de 88 bits, ejecutando 10 permutaciones entre las capturas.

La permutación es compartida entre las etapas de absorción y squeezing. El datapath reutiliza una única S-box de 4 bits y el registro de estado de 88 bits durante las rondas. La incorporación de la constante se realiza de forma serial; al completar los 22 nibbles se aplica la P-layer mediante conexiones combinacionales.

El controlador global administra el flujo de datos y la secuencia de absorción y squeezing. Los contadores de ronda (6 bits) y nibble (5 bits) pertenecen a `spongent_permutation`, sin módulos independientes.

### 2.1. Jerarquía RTL

```text
spongent_top
├── spongent_padding
├── spongent_absorbing
├── spongent_controller
├── spongent_permutation
│   ├── round_counter       (registro interno)
│   ├── nibble_counter      (registro interno)
│   ├── spongent_lfsr
│   └── spongent_datapath
│       ├── lógica AddCounter serial
│       ├── spongent_sbox
│       ├── spongent_player
│       └── spongent_state_register
└── spongent_squeezing
```

`spongent_addcounter.v` y `spongent_round.v` son bloques funcionales de referencia, verificados de manera independiente. No se instancian como módulos separados dentro del núcleo serial final.

### 2.2. Módulos y testbenches

| Módulo RTL | Función | Testbench asociado | Estado |
|---|---|---|---|
| `spongent_sbox.v` | Sustitución no lineal de 4 bits | `tb_spongent_sbox.v` | Verificado |
| `spongent_lfsr.v` | Generación de constantes de ronda | `tb_spongent_lfsr.v` | Verificado |
| `spongent_player.v` | Permutación de los 88 bits | `tb_spongent_player.v` | Verificado |
| `spongent_addcounter.v` | Incorporación paralela de constantes mediante XOR (referencia) | `tb_spongent_addcounter.v` | Verificado |
| `spongent_round.v` | Ronda funcional paralela (referencia) | `tb_spongent_round.v` | Verificado |
| `spongent_state_register.v` | Almacenamiento y desplazamiento del estado | `tb_spongent_state_register.v` | Verificado |
| `spongent_datapath.v` | Procesamiento serial de 4 bits con una S-box | `tb_spongent_datapath.v` | Verificado |
| `spongent_permutation.v` | Ejecución de 45 rondas y control de contadores | `tb_spongent_permutation.v` | Verificado |
| `spongent_padding.v` | Acondicionamiento de mensajes de longitud arbitraria | `tb_spongent_padding.v` | Verificado |
| `spongent_absorbing.v` | Absorción de bloques de 8 bits mediante XOR | `tb_spongent_absorbing.v` | Verificado |
| `spongent_squeezing.v` | Captura y almacenamiento del hash de 88 bits | `tb_spongent_squeezing.v` | Verificado |
| `spongent_controller.v` | Máquina de estados y coordinación de las etapas | `tb_spongent_controller.v` | Verificado |
| `spongent_top.v` | Integración del núcleo completo | `tb_spongent_top.v`, `tb_spongent_power.v` | Verificado en RTL y netlist funcional |

### 2.3. Interfaz del núcleo

| Puerto | Dirección | Ancho | Descripción |
|---|---|---:|---|
| `clk` | Entrada | 1 | Reloj del sistema |
| `rst` | Entrada | 1 | Reset activo en alto |
| `start` | Entrada | 1 | Solicitud de inicio de mensaje |
| `in_data` | Entrada | 8 | Fragmento del mensaje |
| `in_valid` | Entrada | 1 | Fragmento válido |
| `in_last` | Entrada | 1 | Último fragmento del mensaje |
| `in_valid_bits` | Entrada | 4 | Cantidad de bits válidos del fragmento final (0–8, desde el MSB) |
| `in_ready` | Salida | 1 | El núcleo puede aceptar el fragmento |
| `hash_out` | Salida | 88 | Hash resultante |
| `hash_valid` | Salida | 1 | Hash disponible |
| `busy` | Salida | 1 | Procesamiento activo |
| `done` | Salida | 1 | Pulso de finalización |

La transferencia de datos se produce en el flanco ascendente de reloj cuando `in_valid` e `in_ready` están activos. Para un mensaje vacío se envía un fragmento final con cero bits válidos. El hash permanece disponible hasta iniciar un nuevo mensaje o aplicar reset.

## 3. Organización del repositorio

```text
SPONGENT-88_verilog/
├── rtl/                 # 13 módulos Verilog del núcleo y referencias
├── tb/                  # 13 testbenches RTL y un testbench de potencia
├── constraints/
│   └── spongent_constraints.xdc
├── scripts/
│   ├── create_project.tcl
│   └── run_sim.tcl
├── reports/
│   └── power/           # Archivos SAIF y reportes de potencia generados
├── vivado/              # Proyecto local de Vivado (generado)
├── .gitignore
└── README.md
```

El directorio local `vivado/` y numerosos archivos generados por la herramienta están excluidos mediante `.gitignore`. Los reportes de potencia pueden conservarse selectivamente como resultados de investigación.

**Nota sobre los scripts existentes:** `create_project.tcl` corresponde a una exportación inicial que todavía referencia `test_module1.v`; debe actualizarse antes de utilizarlo para reconstruir la versión completa. `run_sim.tcl` abre un proyecto existente y ejecuta el testbench del LFSR, no toda la regresión. Los pasos reproducibles para el núcleo completo se indican en la sección 6.

## 4. Verificación funcional

Se emplearon testbenches individuales y de integración en XSim, además de una simulación funcional postsíntesis sobre la netlist de compuertas mediante `tb_spongent_power.v`.

### 4.1. Resultados de integración

Todos los vectores siguientes produjeron el hash esperado tanto en la simulación RTL como en la simulación funcional postsíntesis, utilizando un reloj de 100 MHz.

| Mensaje | Bits | Bloques con padding | Permutaciones | Ciclos de permutación | Latencia total (µs) | Hash esperado y obtenido |
|---|---:|---:|---:|---:|---:|---|
| Vacío | 0 | 1 | 11 | 10 890 | 109,140 | `A0C6C93510FE871F385A7F` |
| A | 8 | 2 | 12 | 11 880 | 119,060 | `6607AA3B8A54B27B6BD1B7` |
| ABC | 24 | 4 | 14 | 13 860 | 138,900 | `A499952C009C46455E8C33` |
| hello | 40 | 6 | 16 | 15 840 | 158,740 | `4206D5F6D7252559B5FAD8` |
| 101 (mensaje de 3 bits) | 3 | 1 | 11 | 10 890 | 109,140 | `9519AEC8A075EDA55158EC` |
| Sponge + Present = Spongent | 216 | 28 | 38 | 37 620 | 376,980 | `69971BF96DEF95BFC46822` |

Resumen: **6/6 mensajes aprobados**, 102 permutaciones y 100 980 ciclos de procesamiento de permutación en la verificación RTL. El testbench de potencia confirmó los seis hashes y las mismas latencias a nivel de netlist.

Para un mensaje de L bits, el número de bloques después del padding es B = floor(L/8) + 1. Se ejecutan B + 10 permutaciones, con 990 ciclos de procesamiento por permutación. Las capturas de squeezing son siempre 11.

### 4.2. Procedencia de los vectores

El mensaje `Sponge + Present = Spongent` y su digest `69971BF96DEF95BFC46822` corresponden al ejemplo oficial de hash SPONGENT-88 de **ISO/IEC 29192-5:2016, Anexo B, sección B.2.2**. Los otros cinco digests proceden de un modelo software de referencia separado del RTL; no son vectores publicados individualmente en la norma. El código del modelo software todavía no está incluido en el repositorio.

El anexo también publica el resultado de la permutación completa para el estado inicial `0000000000000000000053`: `F69A7BE47D03C39920CD9E`. Incorporar este caso al testbench de permutación está pendiente.

Superar los vectores de prueba aporta evidencia de corrección funcional; no equivale a una certificación ni a una verificación exhaustiva de seguridad.

## 5. Caracterización preliminar

### 5.1. Plataforma y condiciones

| Parámetro | Valor |
|---|---|
| Herramienta | AMD/Xilinx Vivado 2023.1 |
| Simulador | XSim |
| FPGA | Artix-7 `xc7a35tcpg236-1` |
| Speed grade | -1 |
| Top de síntesis | `spongent_top` |
| Frecuencia objetivo | 100 MHz |
| Temperatura ambiente de estimación de potencia | 25 °C |
| Estado del diseño | Sintetizado; sin placement ni routing |
| Modelo de proceso de potencia | Típico |
| Fecha de los reportes de integración y potencia | 2026-12-21 |

### 5.2. Utilización de recursos postsíntesis

| Recurso | Utilizados | Disponibles | Utilización |
|---|---:|---:|---:|
| Slice LUTs | 153 | 20 800 | 0,74 % |
| Flip-flops | 206 | 41 600 | 0,50 % |
| Block RAM tiles | 0 | 50 | 0,00 % |
| DSPs | 0 | 90 | 0,00 % |
| Clock buffers (BUFG) | 1 | 32 | 3,13 % |
| Bonded IOB | 109 | 106 | 102,83 % |

Utilización jerárquica del núcleo:

| Módulo | LUTs | Flip-flops |
|---|---:|---:|
| Padding | 11 | 1 |
| Controller | 24 | 6 |
| Permutation (incluye datapath y LFSR) | 111 | 107 |
| Squeezing | 7 | 92 |
| **Total** | **153** | **206** |

Dentro de la permutación: 11 LUTs y 13 flip-flops corresponden al control local, 89 LUTs y 88 flip-flops al datapath, y 11 LUTs y 6 flip-flops al LFSR. Los resultados se reportan según la jerarquía optimizada por Vivado; las operaciones absorb y otras combinacionales pueden quedar integradas en la lógica de módulos vecinos.

El núcleo ocupa menos del 1 % de LUTs y flip-flops disponibles. Sin embargo, la interfaz paralela utiliza 109 pines frente a los 106 disponibles. Este límite no impide la síntesis o las simulaciones, pero requiere una interfaz de menor ancho o un flujo fuera de contexto (OOC) para la futura caracterización física.

### 5.3. Análisis temporal postsíntesis

Restricción de reloj en `constraints/spongent_constraints.xdc`:

```tcl
create_clock -period 10.000 -name sys_clk [get_ports clk]
```

| Métrica | Resultado |
|---|---:|
| Worst Negative Slack (WNS) | +5,563 ns |
| Total Negative Slack (TNS) | 0,000 ns |
| Worst Hold Slack (WHS) | +0,139 ns |
| Total Hold Slack (THS) | 0,000 ns |
| Endpoints con violaciones de setup / hold | 0 / 0 |
| Retardo del camino de datos crítico | 3,824 ns |
| Niveles lógicos del camino crítico | 3 |
| Período mínimo estimado (10 ns − WNS) | 4,437 ns |
| Frecuencia máxima preliminar estimada | ≈225,38 MHz |

El camino crítico reportado une la FSM del controlador global con el registro del LFSR dentro de la permutación. Se cumplen las restricciones temporales internas de 100 MHz. La frecuencia máxima es una extrapolación postsíntesis, no una frecuencia demostrada post-route. Las restricciones de retardo de entradas y salidas externas aún no están definidas (16 entradas y 92 salidas).

### 5.4. Estimación de potencia postsíntesis

Se evaluaron tres métodos a 100 MHz:

1. **Vectorless:** actividad estimada por propagación probabilística, sin archivo de simulación.
2. **SAIF RTL:** actividad obtenida durante la simulación funcional RTL de los seis mensajes.
3. **SAIF gate-level:** actividad obtenida sobre la netlist funcional postsíntesis, con los mismos seis mensajes.

| Métrica | Vectorless | SAIF RTL | SAIF gate-level |
|---|---:|---:|---:|
| Potencia total on-chip | 82 mW | 74 mW | 76 mW |
| Potencia estática del dispositivo | 70 mW | 70 mW | 70 mW |
| Potencia dinámica | 12 mW | 4 mW | 6 mW |
| Potencia de reloj | 3 mW | 3 mW | 3 mW |
| Potencia de señales | 1 mW | < 1 mW | 2 mW |
| Potencia de Slice Logic | < 1 mW | < 1 mW | < 1 mW |
| Potencia I/O | 8 mW | < 1 mW | < 1 mW |
| Redes anotadas | N/A | 142/503 | 503/503 |
| Cobertura de redes | N/A | 28 % | 100 % |
| Confianza global del reporte | Baja | Media | Alta |

El resultado de referencia actual es **6 mW de potencia dinámica y 76 mW de potencia total on-chip**, con todas las redes relacionadas en el análisis SAIF gate-level.

Potencia dinámica jerárquica del reporte gate-level:

| Módulo (valores inclusivos) | Potencia estimada |
|---|---:|
| Núcleo completo | 6 mW |
| Permutation | 4 mW |
| Datapath (dentro de Permutation) | 3 mW |
| State register (dentro de Datapath) | 3 mW |
| Squeezing | 1 mW |

Los valores jerárquicos incluyen sus submódulos, no son aditivos y están redondeados por Vivado. Aproximadamente dos tercios de la potencia dinámica corresponden a la permutación.

Los 70 mW estáticos corresponden al dispositivo FPGA completo, no exclusivamente al núcleo. La diferencia entre los tres métodos de potencia refleja un cambio en la estimación de actividad, no una optimización física del circuito.

### 5.5. Energía preliminar de la carga de trabajo

La ventana SAIF gate-level contiene los seis mensajes, la inicialización y las pausas del testbench:

| Parámetro | Resultado |
|---|---:|
| Escala temporal SAIF | 1 ps |
| Duración SAIF | 1 012 336 000 ps = 1,012336 ms |
| Potencia dinámica promedio reportada | ≈6 mW |
| Energía dinámica estimada de los seis mensajes | ≈6,07 µJ |
| Energía dinámica promedio por hash de esta carga | ≈1,01 µJ/hash |

La energía se calcula como E = P_promedio × t_ventana. El promedio por hash divide la energía de la ventana completa entre seis. No equivale a la energía individual de cada uno de los mensajes. La caracterización por mensaje, la separación de reposo y actividad, y el barrido de frecuencia quedan pendientes.

**Limitación:** aun con cobertura SAIF del 100 % y confianza global alta, se trata de una estimación postsíntesis sobre una netlist funcional, sin retardos reales de routing ni glitches temporales completos. No representa mediciones experimentales ni resultados postimplementación o ASIC.

## 6. Reproducción de las pruebas en Vivado

### 6.1. Preparación del proyecto

Si ya existe el proyecto local, abrir `vivado/SPONGENT-88.xpr`. Desde un repositorio recién clonado (sin proyecto existente), se puede crear manualmente desde la consola Tcl de Vivado; ejecutar estando en la raíz del repositorio:

```tcl
set repo_dir [file normalize [pwd]]
create_project SPONGENT-88 [file join $repo_dir vivado] -part xc7a35tcpg236-1
set_property target_language Verilog [current_project]
add_files -fileset sources_1 [glob [file join $repo_dir rtl *.v]]
add_files -fileset sim_1 [glob [file join $repo_dir tb *.v]]
add_files -fileset constrs_1 [glob [file join $repo_dir constraints *.xdc]]
set_property top spongent_top [get_filesets sources_1]
set_property top tb_spongent_top [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
```

Este procedimiento manual describe la configuración de la versión actual. Debe validarse en una reconstrucción limpia, pues los resultados reportados se obtuvieron desde el proyecto local.

### 6.2. Simulación RTL completa

```tcl
set_property top tb_spongent_top [get_filesets sim_1]
launch_simulation -mode behavioral
restart
run 1300000ns
close_sim
```

La prueba finaliza normalmente a 1 012 096 ns con seis mensajes aprobados. Los testbenches individuales pueden ejecutarse seleccionando su correspondiente *simulation top*.

### 6.3. Síntesis y reportes temporales

```tcl
catch {close_sim}
catch {close_design}
set_property top spongent_top [get_filesets sources_1]
update_compile_order -fileset sources_1
reset_run synth_1
launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1
report_utilization
report_utilization -hierarchical
report_clocks
report_timing_summary
report_power
```

El último comando genera el reporte vectorless cuando aún no se ha importado actividad SAIF.

### 6.4. Generación y análisis del SAIF

Definir `repo_dir` como la ruta absoluta de la raíz del repositorio. Para la caracterización gate-level:

```tcl
set power_dir [file join $repo_dir reports power]
file mkdir $power_dir
catch {close_sim}
catch {close_design}
set_property top tb_spongent_power [get_filesets sim_1]
launch_simulation -mode post-synthesis -type functional
restart
open_saif "$power_dir/spongent_top_gate_level.saif"
log_saif [get_objects -r *]
run 1300000ns
close_saif
close_sim
open_run synth_1
read_saif -out_file "$power_dir/saif_gate_level_matching.log" "$power_dir/spongent_top_gate_level.saif"
report_power
report_power -file "$power_dir/spongent_top_power_gate_level.rpt"
```

Para generar la estimación SAIF RTL se utiliza el testbench `tb_spongent_top` y `launch_simulation -mode behavioral`, con el nombre de archivo `spongent_top_activity.saif`. Se importa posteriormente en el diseño sintetizado del mismo modo. Vivado elimina por defecto los dos niveles jerárquicos del testbench; no es necesario especificar `-strip_path` para estos archivos.

En los archivos generados localmente en `reports/power/` se encuentran:

| Archivo | Descripción |
|---|---|
| `spongent_top_activity.saif` | Actividad de la simulación RTL de integración |
| `spongent_top_gate_level.saif` | Actividad de la simulación funcional postsíntesis |
| `spongent_top_power_saif_v2.rpt` | Reporte SAIF RTL, con corrección de importación |
| `spongent_top_power_gate_level.rpt` | Reporte de referencia actual, con cobertura del 100 % |
| `saif_matching_v2.log` y `saif_gate_level_matching.log` | Diagnóstico de correspondencia de redes |

Los archivos `.rpt` y `.log` son ignorados por la configuración Git actual; su presencia local no implica que estén versionados. Los pasos anteriores permiten regenerarlos.

## 7. Estado y trabajo futuro

| Etapa | Estado |
|---|---|
| Diseño RTL de todos los módulos | Completado |
| Verificación RTL individual e integración | Completado |
| Verificación del hash de referencia ISO | Aprobada |
| Verificación funcional postsíntesis (6 mensajes) | Aprobada |
| Síntesis lógica y análisis temporal interno a 100 MHz | Completados |
| Estimación vectorless y SAIF RTL | Completadas |
| Estimación SAIF gate-level (100 % de redes) | Completada |
| Actualización de scripts de recreación y regresión | Pendiente |
| Caracterización por mensaje, en reposo y por frecuencia | Pendiente |
| Comparación de arquitecturas de datapath | Pendiente |
| Implementación física FPGA (wrapper u OOC, placement y routing) | Pendiente |
| Medición física de potencia | Pendiente |
| Migración y caracterización ASIC | Pendiente |

## 8. Referencias

- A. Bogdanov et al., **SPONGENT: A Lightweight Hash Function**, CHES 2011. [Artículo original (IACR)](https://iacr.org/archive/ches2011/69170311/69170311.pdf).
- **ISO/IEC 29192-5:2016**, *Lightweight cryptography — Part 5: Hash-functions*, Anexo B.2.2. [Ficha oficial ISO](https://www.iso.org/standard/67173.html).
- AMD, **Vivado Design Suite User Guide: Power Analysis and Optimization (UG907)**, versión 2023.1. [Análisis basado en SAIF](https://docs.amd.com/r/2023.1-English/ug907-vivado-power-analysis-optimization/Vector-SAIF-Based-Power-Analysis).
- AMD, **Vivado Design Suite User Guide: Logic Simulation (UG900)**, versión 2023.1. [Análisis de potencia con Vivado Simulator](https://docs.amd.com/r/2023.1-English/ug900-vivado-logic-simulation/Power-Analysis-Using-Vivado-Simulator).

