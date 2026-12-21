## Arquitectura implementada

El proyecto implementa la función hash ligera **SPONGENT-88** sobre una FPGA utilizando Verilog HDL, siguiendo la arquitectura serial presentada por Bogdanov et al. en *SPONGENT: A Lightweight Hash Function*.

El diseño está orientado a evaluar el consumo de potencia y la utilización de recursos de hardware, mediante una arquitectura con **datapath de 4 bits** que reutiliza los componentes de procesamiento a lo largo de las rondas de permutación.

### Parámetros de SPONGENT-88

| Parámetro | Valor |
|---|---|
| Tamaño del hash (\(n\)) | 88 bits |
| Estado interno (\(b\)) | 88 bits |
| Rate (\(r\)) | 8 bits |
| Capacity (\(c\)) | 80 bits |
| Número de rondas (\(R\)) | 45 |
| Datapath | 4 bits |
| Ciclos por ronda | 22 |
| Ciclos por permutación | 990 |
| Frecuencia de operación | 100 kHz |
| Período de reloj | 10 µs |

### Organización de la arquitectura

La implementación se divide en cuatro etapas principales:

1. **Padding:** acondicionamiento del mensaje mediante la adición de un bit `1` y los ceros necesarios para completar bloques de 8 bits.
2. **Absorbing Phase:** incorporación de los bloques del mensaje al estado interno mediante operaciones XOR.
3. **PRESENT-type Permutation:** transformación del estado de 88 bits mediante 45 rondas, utilizando AddCounter, S-box y P-layer.
4. **Squeezing Phase:** extracción de bloques de 8 bits hasta completar los 88 bits del hash.

La permutación PRESENT-type es compartida entre las fases de Absorbing y Squeezing, evitando duplicar los recursos de procesamiento.

### Organización de módulos Verilog

La siguiente estructura representa la organización funcional del núcleo serial.

```text
spongent_top
│
├── spongent_padding
├── spongent_controller
├── spongent_absorbing
├── spongent_permutation
│   ├── round_counter
│   ├── nibble_counter
│   ├── spongent_lfsr
│   └── spongent_datapath
│       ├── spongent_state_register
│       ├── Lógica AddCounter serial
│       ├── spongent_sbox
│       └── spongent_player
└── spongent_squeezing
```

### Estado de implementación

| Módulo | Descripción | Estado |
|---|---|---|
| `spongent_sbox.v` | Sustitución no lineal de 4 bits | ✅ Verificado |
| `spongent_lfsr.v` | Generación de constantes de ronda | ✅ Verificado |
| `spongent_player.v` | Permutación de 88 bits | ✅ Verificado |
| `spongent_addcounter.v` | Incorporación de constantes mediante XOR | ✅ Verificado |
| `spongent_round.v` | Integración funcional de una ronda | ✅ Verificado |
| `spongent_state_register.v` | Almacenamiento del estado interno | ✅ Verificado |
| `spongent_datapath.v` | Procesamiento serial de 4 bits | ✅ Verificado |
| `spongent_permutation.v` | Ejecución de 45 rondas | ✅ Verificado |
| `spongent_padding.v` | Acondicionamiento del mensaje | ✅ Verificado |
| `spongent_absorbing.v` | Absorción de bloques de 8 bits | ✅ Verificado |
| `spongent_squeezing.v` | Extracción del hash de 88 bits | ✅ Verificado |
| `spongent_controller.v` | Máquina de estados y control de ciclos | ✅ Verificado |
| `spongent_top.v` | Integración del sistema completo | ✅ Verificado |

Los contadores de rondas y nibbles están integrados en la permutación. Los módulos `spongent_addcounter.v` y `spongent_round.v` se conservan como referencias funcionales.

### Resultados en FPGA

| Parámetro | Valor |
|---|---:|
| FPGA | Artix-7 XC7A35T-CPG236-1 |
| LUTs | 153 |
| Flip-flops | 206 |
| Throughput nominal a 100 kHz | 0.808 kbps |
| Verificación del núcleo (RTL y post-síntesis) | 6/6 mensajes |
| Correspondencia SAIF | 503/503 (100 %) |
| Potencia dinámica estimada (VCCINT) | ≈5 µW |
| Potencia estática del dispositivo | ≈70 mW |

La caracterización se realizó después de sintetizar a 100 kHz con Vivado 2023.1, utilizando actividad SAIF de la simulación funcional post-síntesis. Los resultados son estimaciones, no mediciones físicas. La potencia dinámica de VCCINT no representa por sí sola la potencia total de un ASIC.

Los reportes definitivos se encuentran en [reports/synthesis](reports/synthesis/) y [reports/power/100khz_resynth](reports/power/100khz_resynth/). La implementación física en FPGA queda pendiente (109 I/O requeridos frente a 106 disponibles).
