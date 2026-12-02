// Fixed-point adder implementation using synthesizable FixedPoint / ac_fixed wrapper
#include "synth_only/xls_builtin.h"
#include "include/ac_compat/ac_fixed.h"

// Top-level adder proc using ac_fixed<10, 2, true> inputs and ac_fixed<11, 2, true> output
void adder(
    __xls_channel<ac_fixed<10, 2, true>, __xls_channel_dir_In>& ch_a,
    __xls_channel<ac_fixed<10, 2, true>, __xls_channel_dir_In>& ch_b,
    __xls_channel<ac_fixed<11, 2, true>, __xls_channel_dir_Out>& ch_out
) {
    #pragma HLS pipeline II=1
    ac_fixed<10, 2, true> a = ch_a.read();
    ac_fixed<10, 2, true> b = ch_b.read();
    
    // a + b in FixedPoint yields FixedPoint with max fraction bits and max int + 1
    // assigning to ac_fixed<11, 2, true> converts and aligns appropriately
    ac_fixed<11, 2, true> sum = a + b;
    ch_out.write(sum);
}
