"""Starlark rules for High-Level Synthesis (HLS) using Google XLS/XLScc.
Supports C++ to XLS IR and RTL generation with two-way handshake streaming channels.
"""

def _xlscc_verilog_impl(ctx):
    cc_file = ctx.file.src
    ir_file = ctx.actions.declare_file(ctx.label.name + ".ir")
    opt_ir_file = ctx.actions.declare_file(ctx.label.name + ".opt.ir")
    verilog_file = ctx.actions.declare_file(ctx.label.name + ".v")
    
    xlscc_tool = ctx.attr.xlscc_path
    opt_tool = ctx.attr.opt_path
    codegen_tool = ctx.attr.codegen_path
    synth_dir = ctx.attr.synth_only_dir
    
    block_pb = ctx.file.block_pb
    
    # Step 1: C++ to XLS IR with HLS block FIFO channel specification
    # Support both internal kBuiltinHeaderLoc and user includes
    cmd_ir = "mkdir -p xls/contrib/xlscc && " + \
             "ln -sfn " + synth_dir + " xls/contrib/xlscc/synth_only && " + \
             "ln -sfn " + synth_dir + " synth_only && " + \
             xlscc_tool + " --top=" + ctx.attr.top + " --block_pb=" + block_pb.path + " --block_pb_text=true " + cc_file.path + " --out=" + ir_file.path
    
    ctx.actions.run_shell(
        inputs = [cc_file, block_pb],
        outputs = [ir_file],
        command = cmd_ir,
        mnemonic = "XlsccToIr",
    )
    
    # Step 2: IR Optimization via opt_main
    cmd_opt = opt_tool + " --output_path=" + opt_ir_file.path + " " + ir_file.path
    ctx.actions.run_shell(
        inputs = [ir_file],
        outputs = [opt_ir_file],
        command = cmd_opt,
        mnemonic = "XlsOptimizeIr",
    )
    
    # Step 3: Codegen to Verilog with two-way handshake ports (_data, _vld, _rdy)
    cmd_verilog = codegen_tool + " --generator=pipeline --clock_period_ps=" + str(ctx.attr.clock_period_ps) + " " + \
                  "--pipeline_stages=" + str(ctx.attr.pipeline_stages) + " --delay_model=" + ctx.attr.delay_model + " " + \
                  "--reset=" + ctx.attr.reset + " " + \
                  "--streaming_channel_data_suffix=\"" + ctx.attr.channel_data_suffix + "\" " + \
                  "--streaming_channel_valid_suffix=\"" + ctx.attr.channel_valid_suffix + "\" " + \
                  "--streaming_channel_ready_suffix=\"" + ctx.attr.channel_ready_suffix + "\" " + \
                  "--output_verilog_path=" + verilog_file.path + " " + opt_ir_file.path
    
    ctx.actions.run_shell(
        inputs = [opt_ir_file],
        outputs = [verilog_file],
        command = cmd_verilog,
        mnemonic = "XlsIrToVerilog",
    )
    
    return [
        DefaultInfo(files = depset([verilog_file])),
    ]

xlscc_verilog = rule(
    implementation = _xlscc_verilog_impl,
    attrs = {
        "src": attr.label(mandatory = True, allow_single_file = [".cc", ".cpp"]),
        "top": attr.string(mandatory = True),
        "block_pb": attr.label(mandatory = True, allow_single_file = True),
        "pipeline_stages": attr.int(default = 1),
        "clock_period_ps": attr.int(default = 1000),
        "delay_model": attr.string(default = "unit"),
        "reset": attr.string(default = "rst"),
        "channel_data_suffix": attr.string(default = "_data"),
        "channel_valid_suffix": attr.string(default = "_vld"),
        "channel_ready_suffix": attr.string(default = "_rdy"),
        "xlscc_path": attr.string(default = "/opt/xls/xls/contrib/xlscc/xlscc"),
        "opt_path": attr.string(default = "/opt/xls/xls/tools/opt_main"),
        "codegen_path": attr.string(default = "/opt/xls/xls/tools/codegen_main"),
        "synth_only_dir": attr.string(default = "/opt/xls/xls/contrib/xlscc/synth_only"),
    },
)
