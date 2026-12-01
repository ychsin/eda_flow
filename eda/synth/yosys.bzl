"""Starlark rules for Logic Synthesis using Yosys.
Supports Layered TCL architecture (Flow Layer + Platform/PDK Layer).
"""

def _yosys_synth_impl(ctx):
    netlist_file = ctx.actions.declare_file(ctx.label.name + ".v")
    stat_file = ctx.actions.declare_file(ctx.label.name + ".stat")
    log_file = ctx.actions.declare_file(ctx.label.name + ".log")
    
    src_files = ctx.files.srcs
    src_paths = [f.path for f in src_files]
    
    flow_tcl = ctx.file._flow_tcl
    platform_tcl = ctx.file.platform_tcl if ctx.file.platform_tcl else ctx.file._default_platform_tcl
    
    inputs = src_files + [flow_tcl, platform_tcl]
    
    yosys_tool = ctx.attr.yosys_path
    
    # Environment variables configuring the layered TCL flow
    env = {
        "TOP_MODULE": ctx.attr.top,
        "PLATFORM_TCL": platform_tcl.path,
        "OUTPUT_NETLIST": netlist_file.path,
        "STAT_REPORT": stat_file.path,
        "VERILOG_SOURCES": " ".join(src_paths),
        "CLOCK_PERIOD_PS": str(ctx.attr.clock_period_ps),
    }
    
    if ctx.file.sdc:
        inputs.append(ctx.file.sdc)
        env["SDC_FILE"] = ctx.file.sdc.path
    
    cmd = yosys_tool + " -c " + flow_tcl.path + " | tee " + log_file.path
    
    ctx.actions.run_shell(
        inputs = inputs,
        outputs = [netlist_file, stat_file, log_file],
        command = cmd,
        env = env,
        mnemonic = "YosysSynth",
    )
    
    return [
        DefaultInfo(
            files = depset([netlist_file, stat_file, log_file]),
        ),
        OutputGroupInfo(
            netlist = depset([netlist_file]),
            stat = depset([stat_file]),
            log = depset([log_file]),
        ),
    ]

yosys_synth = rule(
    implementation = _yosys_synth_impl,
    attrs = {
        "srcs": attr.label_list(mandatory = True, allow_files = [".v", ".sv"]),
        "top": attr.string(mandatory = True),
        "sdc": attr.label(allow_single_file = [".sdc"]),
        "clock_period_ps": attr.int(default = 0), # 0 = area-optimized (default), >0 = timing-driven delay target in ps
        "platform_tcl": attr.label(allow_single_file = [".tcl"]),
        "yosys_path": attr.string(default = "/opt/oss-cad-suite/bin/yosys"),
        "_flow_tcl": attr.label(
            default = Label("//eda/synth/tcl:synth_flow.tcl"),
            allow_single_file = True,
        ),
        "_default_platform_tcl": attr.label(
            default = Label("//eda/synth/tcl:platforms/asap7.tcl"),
            allow_single_file = True,
        ),
    },
)
