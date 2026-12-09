# Asynchronous FIFO with CDC Verification

**Project 03 of the Advanced VLSI Engineering Portfolio 2027**

Synthesizable dual-clock **Asynchronous FIFO** (`async_fifo.v`) with Gray-code pointer arithmetic, 2-FF CDC synchronizers, per-domain reset synchronizers, overflow/underflow protection, and a multi-frequency self-checking scoreboard.

## Metastability & Verification Limitations (Honest Scope)
- **RTL Simulation Limitation:** Behavioral RTL simulation (`iverilog`, `verilator`, `xsim`) verifies functional pointer synchronization, Gray-code single-bit transitions, and data ordering across asynchronous clock ratios, **but cannot verify physical metastability or MTBF**. Physical CDC signoff requires static CDC structural analysis and library flip-flop setup/hold characterization.

## Running Simulation & Lint

```bash
verilator --lint-only -Wall rtl/async_fifo.v
iverilog -g2012 -Wall -o sim_fifo.vvp rtl/async_fifo.v tb/async_fifo_tb.sv && vvp sim_fifo.vvp
```

## License
MIT — see [LICENSE](LICENSE).
