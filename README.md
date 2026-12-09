# Asynchronous FIFO with CDC Verification

## 1. Project Overview
A synthesizable dual-clock **Asynchronous FIFO** (`async_fifo.v`) with Gray-code pointer arithmetic, 2-flip-flop (2-FF) Clock Domain Crossing (CDC) synchronizers, per-domain reset synchronizers, overflow/underflow protection, and a multi-frequency self-checking scoreboard.

## 2. Problem Statement
Transferring multi-bit data safely between asynchronous clock domains (`wclk` and `rclk`) risks pointer corruption if binary counters are sampled across domains, and risks data loss if full/empty boundaries or reset releases are mishandled.

## 3. Architecture
- **Write Domain (`wclk`, `wrst_sync_n`):** Maintains binary write pointer (`wbin`), Gray-code pointer (`wptr`), and `wfull` flag using the 2-FF-synchronized read pointer (`wq2_rptr`).
- **Read Domain (`rclk`, `rrst_sync_n`):** Maintains binary read pointer (`rbin`), Gray-code pointer (`rptr`), and `rempty` flag using the 2-FF-synchronized write pointer (`rq2_wptr`).
- **Reset Synchronizers:** Per-domain asynchronous-assert, synchronous-deassert reset synchronizers ensure glitch-free exit from reset.

## 4. Block Diagram

```mermaid
flowchart LR
    WR["Write Logic (wclk)"] -->|"wptr (Gray)"| SYNC_R["2-FF Sync (rclk)"]
    SYNC_R -->|"rq2_wptr"| RD["Read Logic (rclk)"]
    RD -->|"rptr (Gray)"| SYNC_W["2-FF Sync (wclk)"]
    SYNC_W -->|"wq2_rptr"| WR
    WR -->|"wdata"| MEM["Dual-Port RAM"]
    MEM -->|"rdata"| RD
```

## 5. RTL Module Descriptions
- `rtl/async_fifo.v` — Parameterized dual-clock FIFO (`DATA_WIDTH=8`, `ADDR_WIDTH=4` default; `ADDR_WIDTH=3` depth 8 in TB for rapid wraparound).

## 6. Design Methodology
- Gray-code pointer encoding (only 1 bit changes per increment), 2-FF synchronizers per domain, and Verilator `-Wall` clean RTL.

## 7. Verification Methodology
- Dual-clock testbench (`tb/async_fifo_tb.sv`) driving independent `wclk` and `rclk` generators with a golden ring-buffer scoreboard verifying exact data order and overflow/underflow protection.

## 8. Test Scenarios
- **Regime 1:** Fast write (`100 MHz`) / slow read (`55.5 MHz`) — 80 transfers.
- **Regime 2:** Slow write (`50 MHz`) / fast read (`125 MHz`) — 80 transfers.
- **Regime 3:** Prime-ratio phase sweep (`7ns` / `11ns` half-periods) — 80 transfers.

## 9. Simulation Instructions

```bash
verilator --lint-only -Wall rtl/async_fifo.v
iverilog -g2012 -Wall -o sim_fifo.vvp rtl/async_fifo.v tb/async_fifo_tb.sv && vvp sim_fifo.vvp
```

## 10. Actual Results
- **Verilator Lint:** 0 warnings/errors.
- **Simulation:** `ALL ASYNC FIFO CDC TESTS PASSED (240 cross-domain transfers verified)`.
  
## Simulation Waveforms

![Asynchronous FIFO Dual-Clock Write and Read Waveform](docs/waveforms/async_fifo_write_read.png)

*Captured from genuine Icarus Verilog simulation (`async_fifo_tb.vcd`, `120.0–340.0 ns` window):*
- **Asynchronous Clocks:** Independent `wclk` (`10 ns` period, 100 MHz) and `rclk` (`18 ns` period, ~55.5 MHz) domains operating concurrently.
- **Write Domain (`wclk`):** `wr_en` pulses push `0xA5, 0xA4, 0xA7, 0xA6, 0xA1, 0xA0, 0xA3, 0xA2, 0xAD, 0xAC` onto `wdata[7:0]`.
- **Read Domain (`rclk`) & CDC Sync:** After 2-FF Gray-pointer synchronization latency, `rempty` deasserts (`~188 ns`) and `rd_en` pops `0xA5, 0xA4, 0xA7, 0xA6, 0xA1, 0xA0` on `rdata[7:0]` in exact FIFO order.


## 11. Known Limitations
- **Metastability Limitation:** Behavioral RTL simulation verifies functional pointer synchronization and data ordering across asynchronous clock ratios, **but cannot verify physical metastability or MTBF**. Physical CDC signoff requires static CDC structural analysis and library flip-flop setup/hold characterization.

## 12. Future Improvements
- Add SymbiYosys formal equivalence properties and almost-full / almost-empty programmable thresholds.

## 13. Tools and Versions
- **Verilator:** `5.032`
- **Icarus Verilog:** `-g2012 -Wall` (Ubuntu CI)

## 14. License
MIT — see [LICENSE](LICENSE).
