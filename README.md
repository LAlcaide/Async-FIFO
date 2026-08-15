# Asynchronous FIFO

A parameterized dual-clock asynchronous FIFO implemented in Verilog for the Intel/Altera Cyclone IV E FPGA.

The project demonstrates clock-domain crossing (CDC), Gray-coded FIFO pointers, two-flop synchronizers, FIFO full/empty detection, static timing analysis, and simulation-based verification.

## Features

- Parameterized data width and FIFO address width
- Independent write and read clock domains
- Binary write/read pointers
- Gray-coded pointers for safe clock-domain crossing
- Two-flop synchronizers for cross-domain pointer transfer
- Full and empty detection
- Dual-clock FIFO memory interface
- Reset support
- SDC timing constraints
- Quartus Prime static timing analysis
- Questa/ModelSim simulation and verification

## The Core Challenge

Comparing a pointer generated on one clock against a pointer sampled on a completely different, unrelated clock is unsafe — several bits can change at once, and a receiving domain that samples mid-transition can catch a corrupted, invalid value. This design solves that using Gray-coded pointers, where consecutive values always differ by exactly one bit, plus an extra lap-tracking bit to distinguish "empty" from "full" at the same buffer position.

Intended system configuration:

```text
Arduino / External Producer
        |
        | 16 MHz wr_clk
        v
   +------------+
   | Async FIFO |
   +------------+
        |
        | 50 MHz rd_clk
        v
   FPGA Logic
```

## Architecture

The FIFO contains separate write and read clock domains.

```text
                 WRITE DOMAIN
                  wr_clk
                    |
                    v
            +-----------------+
            | fifo_write_ctrl |
            +--------+--------+
                     |
              wr_bin / wr_gray
                     |
                     v
               +-----------+
               |   FIFO    |
               |  Memory   |
               +-----------+
                     ^
                     |
              rd_bin / rd_gray
                     |
            +--------+--------+
            | fifo_read_ctrl  |
            +-----------------+
                     ^
                     |
                 READ DOMAIN
                  rd_clk
```

Gray-coded read and write pointers cross between the two clock domains through two-stage synchronizers:

```text
Write Domain                    Read Domain

wr_gray  ----->  2FF  ----->  wr_gray_sync

rd_gray  <-----  2FF  <-----  rd_gray_sync
```

Gray coding ensures that only one pointer bit changes between consecutive values, reducing the risk of observing an invalid multi-bit pointer during clock-domain crossing.

## Full / Empty Detection

- **Empty**: the read side's own Gray pointer exactly equals the synchronized write pointer.
- **Full**: the write side's Gray pointer equals the synchronized read pointer with its top two bits inverted — the standard technique for encoding "one lap apart" using Gray-coded values, verified by hand-tracing multiple scenarios against the comparison formula before trusting it in RTL.

## RTL Modules

| Module | Description |
|---|---|
| `async_fifo` | Top-level asynchronous FIFO |
| `fifo_write_ctrl` | Write pointer, address generation, and full-side control |
| `fifo_read_ctrl` | Read pointer, address generation, and empty-side control |
| `gray_counter` | Binary counter with Gray-code output |
| `sync2` | Two-stage clock-domain synchronizer |
| `fifo_memory` | Dual-clock FIFO memory interface |

## Project Structure

```text
Async-FIFO/
├── rtl/
├── scripts/
├── tb/
├── verification/
│   ├── logs/
│   ├── reports/
│   └── waveforms/
└── README.md
```

## Verification

The design was verified using module-level and top-level testbenches.

| Module | Passed | Failed | Total | Success Rate |
|---|---:|---:|---:|---:|
| `async_fifo` | 500 | 0 | 500 | 100% |
| `fifo_memory` | 6 | 0 | 6 | 100% |
| `fifo_read_ctrl` | 8 | 0 | 8 | 100% |
| `gray_counter` | 37 | 0 | 37 | 100% |
| `sync2` | 6 | 0 | 6 | 100% |
| **Overall** | **557** | **0** | **557** | **100%** |

**557/557 tests passed with 0 failures.**

Beyond directed test cases, two verification approaches specifically targeted the properties the design's correctness depends on:

- **Exhaustive Gray-code property check**: every transition across a full counter wraparound was checked to confirm exactly one bit changes — the core property the entire CDC-safety argument relies on.
- **Clock-reversal test**: the 500-item random stress test was re-run with the write and read clock speeds reversed mid-simulation, confirming the design has no hidden dependency on which clock domain happens to be faster.

A Python automation tool was used to parse ModelSim transcript output and generate the aggregate pass/fail results above across the full test suite.

### Waveforms

**Gray-code wraparound** — `bin_count` and `gray_count` across a full counter wraparound. Every consecutive Gray value differs from the last by exactly one bit, which is what makes it safe to synchronize across clock domains.

![Gray counter wraparound](Async-FIFO/verification/waveforms/gray_counter_waveform.png)

**Write-side pointer and address generation** — `wr_bin`, `wr_gray`, and `wr_addr` together, showing the lap bit wrapping the address back to 0 and `full` correctly gating the count.

![FIFO write controller](Async-FIFO/verification/waveforms/fifo_write_ctrl_waveform.png)

**Full-system operation** — the FIFO under sustained write/read activity across two independent, unrelated clocks. `full` and `empty` correctly track buffer state as data moves through both domains.

![Async FIFO top-level](Async-FIFO/verification/waveforms/async_fifo_waveform.png)

Additional per-module waveforms are available in `verification/waveforms/`.

## Timing Constraints

The design uses two independent clock domains:

| Clock | Frequency | Period |
|---|---:|---:|
| `wr_clk` | 16 MHz | 62.5 ns |
| `rd_clk` | 50 MHz | 20 ns |

The write and read clocks are explicitly treated as asynchronous using:

```tcl
set_clock_groups -asynchronous \
    -group [get_clocks wr_clk] \
    -group [get_clocks rd_clk]
```

The SDC also contains external interface timing assumptions for the Arduino write interface and the assumed FPGA-to-FPGA read interface. These values represent project-level interface assumptions and should be updated if the actual connected devices or timing specifications change.

## Static Timing Analysis

Target device:

```text
Family: Cyclone IV E
Device: EP4CE6E22C8
```

### Fmax Results

| Clock Domain | Required | Fmax | Result |
|---|---:|---:|---|
| `wr_clk` | 16 MHz | 45.08 MHz | PASS |
| `rd_clk` | 50 MHz | 72.99 MHz | PASS |

Both clock domains exceed their required operating frequencies.

### Timing Analysis

```text
Illegal Clocks:                  0
Unconstrained Clocks:            0
Unconstrained Input Ports:       0
Unconstrained Input Port Paths:  0
Unconstrained Output Ports:      0
Unconstrained Output Port Paths: 0
```

All reported timing paths are constrained under the current SDC model.

## Resource Utilization

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Logic Elements | 132 | 6,272 | ~2% |
| Registers | 96 | — | — |
| I/O Pins | 23 | 92 | ~25% |
| PLLs | 0 | 2 | 0% |
| 9-bit Multipliers | 0 | 30 | 0% |
| Memory Bits | 0 | 276,480 | 0% |

The design uses only a small portion of the available Cyclone IV E resources.

## Design Decisions Worth Noting

- **Reused, not duplicated**: `gray_counter` and `sync2` are each instantiated twice (once per domain) rather than maintained as separate, near-identical hand-written copies.
- **No reset on the FIFO memory array itself** — only the pointers reset. Old data left in the array becomes permanently unaddressable once the pointers reset, so leaving it untouched is harmless and avoids wasted logic.
- **Full/empty detection is implemented inline** in `async_fifo` — each formula is a single `assign` statement, used exactly once, with no reuse case that would justify a dedicated module.

## Tools

- Verilog HDL
- Quartus Prime
- Questa / ModelSim
- Static Timing Analysis
- Synopsys Design Constraints (SDC)

## Current Status

- [x] RTL modules implemented
- [x] Gray-code pointer generation
- [x] Two-flop CDC synchronizers
- [x] Write-side control
- [x] Read-side control
- [x] FIFO full/empty detection
- [x] Module-level verification
- [x] Top-level FIFO verification
- [x] 557/557 tests passing
- [x] Static timing analysis
- [x] Timing constraints
- [x] Resource utilization analysis
- [ ] Physical hardware validation *(simulation and static timing analysis complete; hardware bring-up not yet performed)*
