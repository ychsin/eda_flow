# Timing constraints for Fixed-point MAC
create_clock -name clk -period 1500 [get_ports clk]
set_input_delay -clock clk 50 [all_inputs]
set_output_delay -clock clk 50 [all_outputs]
