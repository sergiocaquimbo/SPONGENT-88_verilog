## Arquitectura propuesta

El proyecto implementará la función hash ligera **SPONGENT-88** sobre una FPGA utilizando Verilog HDL, siguiendo la arquitectura serial presentada por Bogdanov et al. en *SPONGENT: A Lightweight Hash Function*.

El diseño estará orientado a evaluar el consumo de potencia y la utilización de recursos de hardware, mediante una arquitectura con **datapath de 4 bits** que reutiliza los componentes de procesamiento a lo largo de las rondas de permutación.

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

### Organización de la arquitectura

La implementación se divide en cuatro etapas principales:

1. **Padding:** acondicionamiento del mensaje mediante la adición de un bit `1` y los ceros necesarios para completar bloques de 8 bits.
2. **Absorbing Phase:** incorporación de los bloques del mensaje al estado interno mediante operaciones XOR.
3. **PRESENT-type Permutation:** transformación del estado de 88 bits mediante 45 rondas, utilizando AddCounter, S-box y P-layer.
4. **Squeezing Phase:** extracción de bloques de 8 bits hasta completar los 88 bits del hash.

La permutación PRESENT-type será compartida entre las fases de Absorbing y Squeezing, evitando duplicar los recursos de procesamiento.

### Organización de módulos Verilog

La siguiente estructura representa la organización funcional propuesta. Los módulos podrán ajustarse durante el desarrollo y la optimización del datapath serial.

```text
spongent_top
│
├── spongent_padding
│
├── spongent_controller
│   ├── round_counter
│   └── nibble_counter
│
├── spongent_absorbing
│
├── spongent_permutation
│   ├── spongent_datapath
│   │   ├── spongent_state_register
│   │   ├── spongent_addcounter
│   │   ├── spongent_sbox
│   │   └── P-layer routing
│   │
│   └── spongent_lfsr
│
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
| `spongent_top.v` | Integración del sistema completo | ⏳ Pendiente |

Los contadores de rondas y nibbles podrán implementarse dentro del controlador, sin necesidad de crear módulos independientes.

### Estrategia de implementación

El desarrollo se realizará incrementalmente, verificando cada módulo mediante testbenches en Vivado antes de integrarlo.

Inicialmente, se implementarán versiones funcionales de las operaciones criptográficas para comprobar su correspondencia con el algoritmo de referencia. Posteriormente, estas operaciones se integrarán en una arquitectura serial de 4 bits, utilizando una única S-box y reutilizando el hardware durante las 45 rondas.

Finalmente, se evaluarán la utilización de LUT y flip-flops, la frecuencia de operación, la latencia y el consumo de potencia estimado de la implementación FPGA.