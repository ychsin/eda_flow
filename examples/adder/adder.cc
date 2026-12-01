
#include "synth_only/xls_builtin.h"

void adder(
    __xls_channel<int, __xls_channel_dir_In>& ch_a,
    __xls_channel<int, __xls_channel_dir_In>& ch_b,
    __xls_channel<int, __xls_channel_dir_Out>& ch_out
) {
    #pragma HLS pipeline II=1
    int a = ch_a.read();
    int b = ch_b.read();
    ch_out.write(a + b);
}
