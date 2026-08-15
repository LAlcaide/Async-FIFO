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

## Why an Asynchronous FIFO

A FIFO connects two sides that don't share a clock: a write side driven by `wr_clk` and a read side driven by `rd_clk`. Comparing a raw binary pointer generated on one clock against a value sampled on the other is unsafe — several bits of a binary counter can change at once, and a receiving domain that samples mid-transition can catch a torn value that was never actually a real count. Gray-coded pointers avoid this by construction: consecutive Gray-code values always differ in exactly one bit, so a synchronizer can only ever catch the old value or the new value, never an invalid state in between.

Determining full versus empty from Gray-coded pointers alone has its own subtlety: the same pointer position can mean either "nothing has been written" or "the buffer is completely full, having lapped the read side exactly once." Distinguishing these requires one extra bit per pointer, beyond what's needed to address the memory, used purely to track which lap the pointer is currently on.

For this project, the intended system configuration is:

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

The FIFO provides the clock-domain boundary between the 16 MHz write domain and the 50 MHz read domain.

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

- **Empty**: the read side's own Gray pointer exactly equals the synchronized write pointer — nothing has been written that hasn't already been read.
- **Full**: the write side's Gray pointer equals the synchronized read pointer with its top two bits inverted — the write side has lapped the read side by exactly one full cycle at the same memory address. The inverted-MSB comparison is the standard technique for encoding "one lap apart" using Gray-coded values, verified by hand-tracing multiple scenarios (empty, full, and partially full) against the comparison formula before trusting it in RTL.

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

Beyond directed test cases, two verification approaches specifically targeted the properties the design's correctness actually depends on:

- **Exhaustive Gray-code property check**: rather than spot-checking a handful of transitions, every transition across a full counter wraparound was checked to confirm exactly one bit changes — the core property the entire CDC-safety argument relies on.
- **Clock-reversal test**: the 500-item random stress test was re-run a second time with the write and read clock speeds reversed mid-simulation, confirming the design has no hidden dependency on which clock domain happens to be faster.

Simulation logs, reports, and waveforms are stored in:

```text
verification/
├── logs/
├── reports/
└── waveforms/
```

A Python automation tool was used to parse ModelSim transcript output and generate the aggregate pass/fail results shown above across the full test suite.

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

The SDC also contains external interface timing assumptions for the Arduino write interface and the assumed FPGA-to-FPGA read interface.

These values represent project-level interface assumptions and should be updated if the actual connected devices or timing specifications change.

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

The final Timing Analyzer report showed:

```text
Illegal Clocks:                  0
Unconstrained Clocks:            0
Unconstrained Input Ports:       0
Unconstrained Input Port Paths:  0
Unconstrained Output Ports:      0
Unconstrained Output Port Paths: 0
```

This indicates that all reported timing paths are constrained under the current SDC model.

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

## Clock-Domain Crossing

The FIFO uses Gray-coded pointers and two-stage synchronizers to safely transfer pointer information between the independent clock domains.

The write-side pointer is used for write addressing and full detection, while the read-side pointer is used for read addressing and empty detection.

## Design Decisions Worth Noting

- **Reused, not duplicated**: `gray_counter` and `sync2` are each instantiated twice (once per domain) rather than maintained as separate, near-identical hand-written copies for the write and read sides — reducing the risk of the two sides silently drifting apart over time.
- **No reset on the FIFO memory array itself** — only the pointers reset. Clearing the storage array on every reset is unnecessary: once the pointers reset, any old data left in the array becomes permanently unaddressable, so leaving it untouched is harmless and avoids wasted logic.
- **Full/empty detection is implemented inline** in `async_fifo` rather than as a separate module — each formula is a single `assign` statement, used exactly once, with no reuse case that would justify a dedicated module.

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
