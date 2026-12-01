# ==============================================================================
# eda_flow: OpenSTA Zero-Wireload Model (ZWLM) Static Timing Analysis Flow
# ==============================================================================

if { ! [info exists ::env(NETLIST)] } {
    error "NETLIST environment variable is required."
}
if { ! [info exists ::env(TOP_MODULE)] } {
    error "TOP_MODULE environment variable is required."
}

set NETLIST $::env(NETLIST)
set TOP $::env(TOP_MODULE)
set SDC_FILE [expr {[info exists ::env(SDC_FILE)] ? $::env(SDC_FILE) : ""}]
set CLOCK_PERIOD_PS [expr {[info exists ::env(CLOCK_PERIOD_PS)] ? $::env(CLOCK_PERIOD_PS) : 0}]
set PLATFORM_STA_TCL [expr {[info exists ::env(PLATFORM_STA_TCL)] ? $::env(PLATFORM_STA_TCL) : ""}]

puts "================================================================================"
puts "  eda_flow: OpenSTA Static Timing Analysis Report (Zero Wireload Model)"
puts "  Top Module: $TOP"
puts "================================================================================"

# Step 1: Load Platform Liberty Libraries (e.g. ASAP7)
if { $PLATFORM_STA_TCL ne "" && [file exists $PLATFORM_STA_TCL] } {
    source $PLATFORM_STA_TCL
} else {
    set LIB_DIR "/opt/stdcell/asap7/lib/NLDM"
    read_liberty $LIB_DIR/asap7sc7p5t_SEQ_RVT_TT_nldm_220123.lib
    read_liberty $LIB_DIR/asap7sc7p5t_SIMPLE_RVT_TT_nldm_211120.lib
    read_liberty $LIB_DIR/asap7sc7p5t_INVBUF_RVT_TT_nldm_220122.lib
    read_liberty $LIB_DIR/asap7sc7p5t_OA_RVT_TT_nldm_211120.lib
    read_liberty $LIB_DIR/asap7sc7p5t_AO_RVT_TT_nldm_211120.lib
}

# Step 2: Read synthesized gate-level netlist & link design
puts "=== eda_flow: Loading netlist: $NETLIST ==="
read_verilog $NETLIST
link_design $TOP

# Step 3: Apply Timing Constraints (SDC or clock_period_ps)
if { $SDC_FILE ne "" && [file exists $SDC_FILE] } {
    puts "=== eda_flow: Sourcing SDC constraints: $SDC_FILE ==="
    read_sdc $SDC_FILE
} elseif { $CLOCK_PERIOD_PS > 0 } {
    puts "=== eda_flow: Creating default clock with period: ${CLOCK_PERIOD_PS}ps ==="
    create_clock -name clk -period $CLOCK_PERIOD_PS [get_ports clk]
    set_input_delay -clock clk [expr {$CLOCK_PERIOD_PS * 0.1}] [all_inputs]
    set_output_delay -clock clk [expr {$CLOCK_PERIOD_PS * 0.1}] [all_outputs]
} else {
    create_clock -name clk -period 1500 [get_ports clk]
}

# Step 4: Generate STA reports
puts "
=== 1. SETUP / MAX DELAY CHECKS ==="
report_checks -path_delay max -fields {input_pin slew cap net fanout} -digits 3

puts "
=== 2. HOLD / MIN DELAY CHECKS ==="
report_checks -path_delay min -digits 3

puts "
=== eda_flow: OpenSTA Timing Analysis Complete ==="
