# Timing constraints for adder
create_clock -name clk -period 0.4 [get_ports clk]
set_input_delay -clock clk 0.05 [all_inputs -no_clocks]
set_output_delay -clock clk 0.05 [all_outputs]
