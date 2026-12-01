# ==============================================================================
# eda_flow: Layer 2 - ASAP7 (7nm FinFET) Platform Mapping Layer
# ==============================================================================

set STDCELL_DIR [expr {[info exists ::env(ASAP7_DIR)] ? $::env(ASAP7_DIR) : "/opt/stdcell/asap7"}]

set DFF_LIB "$STDCELL_DIR/lib/NLDM/asap7sc7p5t_SEQ_RVT_TT_nldm_220123.lib"
set LOGIC_LIB "$STDCELL_DIR/lib/NLDM/asap7sc7p5t_SIMPLE_RVT_TT_nldm_211120.lib"

puts "=== eda_flow:ASAP7: Target DFF Library: $DFF_LIB ==="
puts "=== eda_flow:ASAP7: Target Logic Library: $LOGIC_LIB ==="

# Technology mapping for arithmetic / adders if available
if { [file exists "$STDCELL_DIR/yoSys/cells_adders_R.v"] } {
    techmap -map "$STDCELL_DIR/yoSys/cells_adders_R.v"
}

# DFF mapping
if { [file exists $DFF_LIB] } {
    dfflibmap -liberty $DFF_LIB
} else {
    error "ASAP7 DFF library not found at $DFF_LIB"
}

# ABC Logic mapping to ASAP7 Liberty cells (quote the script string so TCL does not interpret semicolons as command separators)
if { [file exists $LOGIC_LIB] } {
    abc -liberty $LOGIC_LIB -script "+strash;ifraig;scorr;dc2;dretime;strash;dch,-f;map"
} else {
    error "ASAP7 Logic library not found at $LOGIC_LIB"
}
