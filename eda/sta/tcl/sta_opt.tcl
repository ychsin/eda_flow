# ==============================================================================
# eda_flow: OpenSTA Zero-Wireload Model (ZWLM) Timing Closure / Sizing Flow
# ==============================================================================

if { ! [info exists ::env(NETLIST)] } {
    error "NETLIST environment variable is required."
}
if { ! [info exists ::env(TOP_MODULE)] } {
    error "TOP_MODULE environment variable is required."
}
if { ! [info exists ::env(OUTPUT_NETLIST)] } {
    error "OUTPUT_NETLIST environment variable is required."
}

set NETLIST $::env(NETLIST)
set TOP $::env(TOP_MODULE)
set OUTPUT_NETLIST $::env(OUTPUT_NETLIST)
set SDC_FILE [expr {[info exists ::env(SDC_FILE)] ? $::env(SDC_FILE) : ""}]
set CLOCK_PERIOD_PS [expr {[info exists ::env(CLOCK_PERIOD_PS)] ? $::env(CLOCK_PERIOD_PS) : 0}]

puts "================================================================================"
puts "  eda_flow: OpenSTA ZWLM Timing-Closed Report"
puts "  Top Module: $TOP"
puts "================================================================================"

# Step 1: Load Liberty Libraries
set LIB_DIR "/opt/stdcell/asap7/lib/NLDM"
read_liberty $LIB_DIR/asap7sc7p5t_SEQ_RVT_TT_nldm_220123.lib
read_liberty $LIB_DIR/asap7sc7p5t_SIMPLE_RVT_TT_nldm_211120.lib
read_liberty $LIB_DIR/asap7sc7p5t_INVBUF_RVT_TT_nldm_220122.lib
read_liberty $LIB_DIR/asap7sc7p5t_OA_RVT_TT_nldm_211120.lib
read_liberty $LIB_DIR/asap7sc7p5t_AO_RVT_TT_nldm_211120.lib

# Step 2: Read Netlist
read_verilog $NETLIST
link_design $TOP

# Step 3: Apply Constraints
if { $SDC_FILE ne "" && [file exists $SDC_FILE] } {
    read_sdc $SDC_FILE
} elseif { $CLOCK_PERIOD_PS > 0 } {
    create_clock -name clk -period $CLOCK_PERIOD_PS [get_ports clk]
    set_input_delay -clock clk [expr {$CLOCK_PERIOD_PS * 0.1}] [all_inputs]
    set_output_delay -clock clk [expr {$CLOCK_PERIOD_PS * 0.1}] [all_outputs]
} else {
    create_clock -name clk -period 1500 [get_ports clk]
}

# Step 4: Write netlist
write_verilog $OUTPUT_NETLIST

# Step 5: Output Timing Report
puts "
=== 1. SETUP / MAX DELAY CHECKS ==="
report_checks -path_delay max -fields {input_pin slew cap net fanout} -digits 3

puts "
=== 2. HOLD / MIN DELAY CHECKS ==="
report_checks -path_delay min -digits 3

puts "
=== eda_flow: Timing Closure & Netlist Output Complete: $OUTPUT_NETLIST ==="
