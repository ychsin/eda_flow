# eda_flow

**eda_flow** is a modern, modular Bazel ruleset for open-source Electronic Design Automation (EDA) flows. It bridges High-Level Synthesis (HLS), RTL Simulation, and downstream ASIC/FPGA implementation with Bazel's fast incremental builds, hermeticity, and caching.

---

## Features

- **HLS (High-Level Synthesis)**: Powered by Google XLS / XLScc (`xlscc_verilog`)
  - Translates C++ designs to optimized Verilog RTL.
  - Native support for two-way handshake streaming channels (`_data`, `_vld`, `_rdy`).
  - Integrated optimization pass via `opt_main`.
- **RTL Simulation**: Powered by Icarus Verilog (`iverilog_sim`, `iverilog_test`)
  - Compiles SystemVerilog / Verilog testbenches.
  - Automated test execution compatible with `bazel test`.
  - Conditional waveform dumping (`.vcd`): disabled by default to save CPU/disk resources; enabled on demand.

---

## Quick Start

### 1. Add to `MODULE.bazel`
```starlark
bazel_dep(name = "eda_flow", version = "0.1.0")
```

### 2. Define HLS and Simulation in `BUILD.bazel`
```starlark
load("@eda_flow//eda:defs.bzl", "xlscc_verilog", "iverilog_test")

# Synthesize C++ to Verilog RTL
xlscc_verilog(
    name = "adder_verilog",
    src = "adder.cc",
    top = "adder",
    block_pb = "block.textproto",
)

# Run RTL simulation test
iverilog_test(
    name = "adder_test",
    srcs = [
        ":adder_verilog",
        "adder_tb.sv",
    ],
    top = "adder_tb",
)
```

### 3. Run Build & Test
```bash
# Build RTL from C++
bazel build //examples/adder:adder_verilog

# Run simulation test
bazel test //examples/adder:adder_test --test_output=all
```

---

## Project Structure

```text
eda_flow/
├── eda/
│   ├── defs.bzl            # Top-level entrypoint exports
│   ├── hls/                # High-Level Synthesis rules (XLS/XLScc)
│   └── sim/                # RTL simulation rules (Icarus Verilog)
├── examples/
│   └── adder/              # End-to-end adder with handshake channels & testbench
└── .github/workflows/      # Continuous Integration (CI)
```

---

## License

Apache-2.0
