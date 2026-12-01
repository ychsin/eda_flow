load("//eda/hls:defs.bzl", _xlscc_verilog = "xlscc_verilog")
load("//eda/sim:defs.bzl", _iverilog_sim = "iverilog_sim", _iverilog_test = "iverilog_test")
load("//eda/synth:defs.bzl", _yosys_synth = "yosys_synth")
load("//eda/sta:defs.bzl", _opensta_sta = "opensta_sta", _opensta_opt = "opensta_opt")

xlscc_verilog = _xlscc_verilog
iverilog_sim = _iverilog_sim
iverilog_test = _iverilog_test
yosys_synth = _yosys_synth
opensta_sta = _opensta_sta
opensta_opt = _opensta_opt
