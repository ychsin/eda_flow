// Fixed-point MAC implementation using synthesizable FixedPoint / ac_fixed wrapper
#include "synth_only/xls_builtin.h"
#include "include/ac_compat/ac_fixed.h"

// input: ac_fixed<10, 2, true> (10-bit signed, Q2.8)
// acc:   ac_fixed<24, 2, true> (24-bit signed, Q2.22)
void mac_proc(
    __xls_channel<ac_fixed<10, 2, true>, __xls_channel_dir_In>& ch_a,
    __xls_channel<ac_fixed<10, 2, true>, __xls_channel_dir_In>& ch_b,
    __xls_channel<ac_fixed<24, 2, true>, __xls_channel_dir_Out>& ch_out
) {
    #pragma HLS pipeline II=1
    ac_fixed<10, 2, true> a = ch_a.read();
    ac_fixed<10, 2, true> b = ch_b.read();
    
    // Product of two Q2.8 is ac_fixed<20, 4, true> (Q4.16)
    auto prod = a * b;
    
    // Static accumulator maintaining Q2.22 state across cycles
    static ac_fixed<24, 2, true> acc;
    acc += prod;
    
    ch_out.write(acc);
}
