"""Starlark rules for Static Timing Analysis (STA) and Zero-Wireload Timing Closure using OpenSTA.
"""

def _opensta_sta_impl(ctx):
    timing_report = ctx.actions.declare_file(ctx.label.name + ".timing.rpt")
    
    v_files = [f for f in ctx.files.netlist if f.extension == "v"]
    if len(v_files) == 0:
        fail("No .v netlist file found in target " + str(ctx.attr.netlist))
    netlist_file = v_files[0]
    
    flow_tcl = ctx.file._flow_tcl
    sta_tool = ctx.attr.sta_path
    
    inputs = [netlist_file, flow_tcl]
    
    env = {
        "NETLIST": netlist_file.path,
        "TOP_MODULE": ctx.attr.top,
        "CLOCK_PERIOD_PS": str(ctx.attr.clock_period_ps),
    }
    
    if ctx.file.sdc:
        inputs.append(ctx.file.sdc)
        env["SDC_FILE"] = ctx.file.sdc.path
        
    cmd = sta_tool + " " + flow_tcl.path + " > " + timing_report.path + " 2>&1"
    
    ctx.actions.run_shell(
        inputs = inputs,
        outputs = [timing_report],
        command = cmd,
        env = env,
        mnemonic = "OpenSta",
    )
    
    return [
        DefaultInfo(files = depset([timing_report])),
    ]

opensta_sta = rule(
    implementation = _opensta_sta_impl,
    attrs = {
        "netlist": attr.label(mandatory = True, allow_files = [".v"]),
        "top": attr.string(mandatory = True),
        "sdc": attr.label(allow_single_file = [".sdc"]),
        "clock_period_ps": attr.int(default = 0),
        "sta_path": attr.string(default = "/usr/bin/sta"),
        "_flow_tcl": attr.label(
            default = Label("//eda/sta/tcl:sta_flow.tcl"),
            allow_single_file = True,
        ),
    },
)

def _opensta_opt_impl(ctx):
    opt_netlist = ctx.actions.declare_file(ctx.label.name + ".v")
    timing_report = ctx.actions.declare_file(ctx.label.name + ".timing.rpt")
    
    v_files = [f for f in ctx.files.netlist if f.extension == "v"]
    if len(v_files) == 0:
        fail("No .v netlist file found in target " + str(ctx.attr.netlist))
    netlist_file = v_files[0]
    
    flow_tcl = ctx.file._opt_flow_tcl
    sta_tool = ctx.attr.sta_path
    
    inputs = [netlist_file, flow_tcl]
    
    env = {
        "NETLIST": netlist_file.path,
        "TOP_MODULE": ctx.attr.top,
        "OUTPUT_NETLIST": opt_netlist.path,
        "CLOCK_PERIOD_PS": str(ctx.attr.clock_period_ps),
    }
    
    if ctx.file.sdc:
        inputs.append(ctx.file.sdc)
        env["SDC_FILE"] = ctx.file.sdc.path
        
    cmd = sta_tool + " " + flow_tcl.path + " > " + timing_report.path + " 2>&1"
    
    ctx.actions.run_shell(
        inputs = inputs,
        outputs = [opt_netlist, timing_report],
        command = cmd,
        env = env,
        mnemonic = "OpenStaOpt",
    )
    
    return [
        DefaultInfo(files = depset([opt_netlist, timing_report])),
    ]

opensta_opt = rule(
    implementation = _opensta_opt_impl,
    attrs = {
        "netlist": attr.label(mandatory = True, allow_files = [".v"]),
        "top": attr.string(mandatory = True),
        "sdc": attr.label(allow_single_file = [".sdc"]),
        "clock_period_ps": attr.int(default = 0),
        "sta_path": attr.string(default = "/usr/bin/sta"),
        "_opt_flow_tcl": attr.label(
            default = Label("//eda/sta/tcl:sta_opt.tcl"),
            allow_single_file = True,
        ),
    },
)
