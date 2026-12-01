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
set FALLBACK_CLOCK_PERIOD_PS [expr {[info exists ::env(CLOCK_PERIOD_PS)] ? $::env(CLOCK_PERIOD_PS) : 0}]

puts "=== eda_flow: Starting Generic Synthesis Flow for Top: $TOP ==="

# ------------------------------------------------------------------------------
# Clock Period Resolution: SDC takes precedence over clock_period_ps attribute
# ------------------------------------------------------------------------------
set RESOLVED_CLOCK_PERIOD_PS 0

if { $SDC_FILE ne "" && [file exists $SDC_FILE] } {
    puts "=== eda_flow: Parsing SDC timing constraints: $SDC_FILE ==="
    set sdc_chan [open $SDC_FILE r]
    set sdc_content [read $sdc_chan]
    close $sdc_chan

    foreach line [split $sdc_content "\n"] {
        set line [string trim $line]
        if { [string match -nocase "*create_clock*" $line] } {
            if { [regexp -nocase -- {-period\s+([0-9.]+)} $line -> sdc_val] } {
                if { $sdc_val < 50.0 } {
                    set RESOLVED_CLOCK_PERIOD_PS [expr {int($sdc_val * 1000.0)}]
                } else {
                    set RESOLVED_CLOCK_PERIOD_PS [expr {int($sdc_val)}]
                }
                puts "=== eda_flow: [PRIORITY] Clock period extracted from SDC: ${sdc_val} (normalized to ${RESOLVED_CLOCK_PERIOD_PS}ps) ==="
                break
            }
        }
    }
}

if { $RESOLVED_CLOCK_PERIOD_PS == 0 } {
    if { $FALLBACK_CLOCK_PERIOD_PS > 0 } {
        set RESOLVED_CLOCK_PERIOD_PS $FALLBACK_CLOCK_PERIOD_PS
        puts "=== eda_flow: [FALLBACK] No clock in SDC; using rule clock_period_ps: ${RESOLVED_CLOCK_PERIOD_PS}ps ==="
    } else {
        puts "=== eda_flow: No clock constraint provided; optimizing for area ==="
    }
}

# Export resolved clock period to environment for platform layers (e.g. asap7.tcl)
set ::env(CLOCK_PERIOD_PS) $RESOLVED_CLOCK_PERIOD_PS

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
