# APB 2.0 Protocol Controller — SystemVerilog

A fully synthesizable APB (Advanced Peripheral Bus) 2.0 controller
implemented in SystemVerilog with a 6-module modular architecture.

## Modules
| Module | Description |
|---|---|
| `apb_fsm` | 3-state FSM: IDLE → SETUP → ACCESS |
| `apb_addr_decoder` | Decodes PADDR to PSEL0–PSEL3 |
| `apb_data_path` | 16-word memory with byte-enable (PSTRB) |
| `apb_protection_logic` | PPROT-based access control |
| `apb_error_logic` | Generates PSLVERR |
| `apb_ready_logic` | PREADY handshake with 2-cycle wait |

## Signals
| Signal | Direction | Width | Description |
|---|---|---|---|
| PCLK | Input | 1 | Clock |
| PRESETn | Input | 1 | Active-low reset |
| PADDR | Input | 8 | Address bus |
| PWDATA | Input | 32 | Write data |
| PRDATA | Output | 32 | Read data |
| PWRITE | Input | 1 | Write enable |
| PSTRB | Input | 4 | Byte strobe |
| PPROT | Input | 3 | Protection level |
| PENABLE | Output | 1 | Enable phase |
| PSLVERR | Output | 1 | Slave error |

## Simulation
Tested with Icarus Verilog 12.0 on EDA Playground.

Test cases included:
- Write operation
- Read operation
- Protection error (PPROT violation)
- Invalid address

## Tools
- Language: SystemVerilog
- Simulator: Icarus Verilog / EDA Playground
- EDA Playground: https://www.edaplayground.com/x/fAwm