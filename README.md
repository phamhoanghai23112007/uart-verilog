# UART Transmitter & Receiver in Verilog

A parameterised UART (8N1: 8 data bits, no parity, 1 stop bit) written in synthesizable Verilog-2001, with self-checking testbenches for each block and for the full TX→RX loopback.

## Features

- **Configurable baud rate** through a single parameter, `CLKS_PER_BIT` (e.g. 434 for 115200 baud at a 50 MHz clock)
- **Single clock domain**: the baud timer produces a one-cycle *enable* pulse rather than a derived clock
- **2-FF synchronizer** on the asynchronous RX input to guard against metastability
- **Mid-bit sampling** with start-bit re-check, which rejects glitches shorter than half a bit
- **Framing-error rejection**: bytes with an invalid stop bit are dropped
- **Self-checking testbenches** (corner-case and random bytes, glitch and bad-stop-bit scenarios) that report PASS/FAIL automatically

## Architecture

```
tx_data  ──► ┌──────────┐  serial  ┌──────────┐ ──► rx_data
tx_start ──► │ uart_tx  │─────────►│ uart_rx  │ ──► rx_valid
tx_busy  ◄── └────┬─────┘          └──────────┘
                  │
             ┌────┴──────┐
             │ baud_tick │
             └───────────┘
```

| Module | Role |
| --- | --- |
| `baud_tick` | Counter that emits a 1-cycle `tick` every `CLKS_PER_BIT` cycles while `en` is high; held at 0 otherwise so each frame starts with full-length bits |
| `uart_tx` | 4-state FSM (IDLE → START → DATA → STOP) with an 8-bit shift register; sends LSB first |
| `uart_rx` | 2-FF synchronizer + 4-state FSM; waits half a bit to reach the centre of the start bit, then samples every `CLKS_PER_BIT` cycles |
| `uart_top` | Connects TX output to RX input for loopback testing |

### Interfaces

**`uart_tx`**

| Port | Dir | Description |
| --- | --- | --- |
| `clk`, `rst` | in | Clock, synchronous active-high reset |
| `tx_start` | in | 1-cycle pulse: start sending `tx_data` |
| `tx_data[7:0]` | in | Byte to send (latched on `tx_start`) |
| `tx` | out | Serial line (idle high) |
| `tx_busy` | out | High while a frame is being sent |

**`uart_rx`**

| Port | Dir | Description |
| --- | --- | --- |
| `clk`, `rst` | in | Clock, synchronous active-high reset |
| `rx` | in | Serial line (asynchronous) |
| `rx_data[7:0]` | out | Last byte received |
| `rx_valid` | out | 1-cycle pulse when a valid byte is received |

## File structure

```
baud_tick.v          Baud-rate enable generator
uart_tx.v            Transmitter
uart_rx.v            Receiver
uart_top.v           TX → RX loopback wrapper
tb_baud_tick.v       Basic testbench for baud_tick
tb_uart_tx.v         Basic testbench: sends 'A' and prints each bit
tb_uart_tx_check.v   Self-checking TX testbench (monitor decodes the line)
tb_uart_rx_check.v   Self-checking RX testbench (glitch + bad stop bit cases)
tb_loopback.v        Self-checking end-to-end testbench
tb_mismatch.v        Baud-rate mismatch experiment
run.sh               Simulation and synthesis shortcuts
```

## Running

Requires [Icarus Verilog](http://iverilog.icarus.com/) (and [Yosys](https://github.com/YosysHQ/yosys) for synthesis).

```bash
chmod +x run.sh      # once
./run.sh tx          # self-checking TX test
./run.sh rx          # self-checking RX test
./run.sh loopback    # end-to-end TX → RX test
./run.sh mismatch    # baud-rate tolerance experiment
./run.sh synth       # synthesis report (Yosys)
./run.sh clean
```

Waveforms are written to `*.vcd` and can be opened in GTKWave or Surfer.

## Verification results

| Test | Stimulus | Result |
| --- | --- | --- |
| TX | 5 corner-case + 20 random bytes | 25/25 PASS |
| RX | 5 corner-case + 20 random bytes, back-to-back; glitch; bad stop bit | 25/25 PASS, glitch and bad frame rejected |
| Loopback | 7 fixed + 50 random bytes, back-to-back | 57/57 PASS |
| Baud mismatch (TX = 100 clk/bit) | RX from 94 to 106 clk/bit | PASS within ±5%, FAIL at ±6% |

The ±5% tolerance matches the expected limit: the last sample (centre of the stop bit) is 9.5 bit-times after the start edge, so accumulated drift must stay below half a bit, i.e. about 0.5 / 9.5 ≈ 5.3%.

A deliberately injected bug (sending MSB first) is caught by the TX testbench: `0x41` is decoded as `0x82`. Bytes `0x00` and `0xFF` still pass in that case, which is why the test set mixes corner cases with random data.

## Synthesis (Yosys, generic cells, `CLKS_PER_BIT = 434`)

- 57 flip-flops, 0 latches, `check` reports 0 problems
- ~214 logic cells (AND/OR/XOR/MUX)
- Yosys re-encodes the RX state machine as one-hot (4 FFs instead of 2), which accounts for the 2 extra flip-flops over a hand count of 55

## Possible extensions

- Parity bit (even/odd) and framing-error output
- 16× oversampling with majority voting on the RX side
- TX/RX FIFOs
- Run on an FPGA board and talk to a PC terminal
