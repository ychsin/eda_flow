# ==============================================================================
# eda_flow: Layer 1 - Generic Synthesis Flow Driver (TCL)
# ==============================================================================

# Import Yosys commands into TCL namespace
yosys -import

if { ! [info exists ::env(TOP_MODULE)] } {
    error "TOP_MODULE environment variable is required."
}
if { ! [info exists ::env(PLATFORM_TCL)] } {
    error "PLATFORM_TCL environment variable is required."
}
if { ! [info exists ::env(OUTPUT_NETLIST)] } {
    error "OUTPUT_NETLIST environment variable is required."
}

set TOP $::env(TOP_MODULE)
set PLATFORM_TCL $::env(PLATFORM_TCL)
set OUTPUT_NETLIST $::env(OUTPUT_NETLIST)
set STAT_REPORT [expr {[info exists ::env(STAT_REPORT)] ? $::env(STAT_REPORT) : ""}]
set VERILOG_SOURCES [expr {[info exists ::env(VERILOG_SOURCES)] ? $::env(VERILOG_SOURCES) : ""}]
set SDC_FILE [expr {[info exists ::env(SDC_FILE)] ? $::env(SDC_FILE) : ""}]
set CLOCK_PERIOD_PS [expr {[info exists ::env(CLOCK_PERIOD_PS)] ? $::env(CLOCK_PERIOD_PS) : ""}]

puts "=== eda_flow: Starting Generic Synthesis Flow for Top: $TOP ==="
if { $SDC_FILE ne "" } {
    puts "=== eda_flow: Using SDC Timing Constraints: $SDC_FILE ==="
}
if { $CLOCK_PERIOD_PS ne "" && $CLOCK_PERIOD_PS > 0 } {
    puts "=== eda_flow: Target Clock Period: ${CLOCK_PERIOD_PS}ps ==="
}

# Step 1: Read all verilog sources with -sv enabled
foreach src [split $VERILOG_SOURCES " "] {
    if { [string trim $src] ne "" } {
        puts "=== eda_flow: Reading Verilog source (-sv): $src ==="
        read_verilog -sv $src
    }
}

# Step 2: Hierarchy check and elaboration
hierarchy -check -top $TOP

# Step 3: Generic High-Level Synthesis & Optimization without ABC
synth -top $TOP -noabc

# Step 4: Source Platform-Specific Mapping Layer (ASAP7, Sky130, Generic, etc.)
puts "=== eda_flow: Sourcing Platform-Specific Layer: $PLATFORM_TCL ==="
source $PLATFORM_TCL

# Step 5: Post-mapping optimization and cleanup
clean
opt_clean -purge

# Step 6: Output Gate-Level Netlist
puts "=== eda_flow: Writing synthesized netlist to: $OUTPUT_NETLIST ==="
write_verilog -noattr $OUTPUT_NETLIST

# Step 7: Statistics and Area Reports
if { $STAT_REPORT ne "" } {
    puts "=== eda_flow: Generating statistics report: $STAT_REPORT ==="
    tee -o $STAT_REPORT stat
} else {
    stat
}

puts "=== eda_flow: Synthesis Complete ==="
