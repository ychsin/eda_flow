"""Starlark rules for RTL simulation using Icarus Verilog (iverilog & vvp).
Supports conditional waveform (.vcd) output (default: disabled / None to save resources).
"""

def _iverilog_sim_impl(ctx):
    sim_bin = ctx.actions.declare_file(ctx.label.name + ".sim")
    log_file = ctx.actions.declare_file(ctx.label.name + ".log")
    
    src_files = ctx.files.srcs
    src_paths = [f.path for f in src_files]
    
    outputs = [sim_bin, log_file]
    
    cmd_compile = "iverilog -g2012 -s " + ctx.attr.top + " -o " + sim_bin.path + " " + " ".join(src_paths)
    
    if ctx.attr.waveform:
        vcd_name = ctx.attr.waveform if ctx.attr.waveform.endswith(".vcd") else (ctx.attr.waveform + ".vcd")
        vcd_file = ctx.actions.declare_file(vcd_name)
        outputs.append(vcd_file)
        cmd_run = "vvp " + sim_bin.path + " +vcd=" + vcd_file.path + " +dump_vcd | tee " + log_file.path
    else:
        cmd_run = "vvp " + sim_bin.path + " | tee " + log_file.path
        
    cmd = cmd_compile + " && " + cmd_run
    
    ctx.actions.run_shell(
        inputs = src_files,
        outputs = outputs,
        command = cmd,
        mnemonic = "IverilogSim",
    )
    
    return [
        DefaultInfo(files = depset(outputs)),
    ]

iverilog_sim = rule(
    implementation = _iverilog_sim_impl,
    attrs = {
        "srcs": attr.label_list(mandatory = True, allow_files = [".v", ".sv"]),
        "top": attr.string(mandatory = True),
        "waveform": attr.string(default = ""),
    },
)

def _iverilog_test_impl(ctx):
    sim_bin = ctx.actions.declare_file(ctx.label.name + ".sim")
    test_sh = ctx.actions.declare_file(ctx.label.name + ".sh")
    
    src_files = ctx.files.srcs
    src_paths = [f.path for f in src_files]
    
    cmd_compile = "iverilog -g2012 -s " + ctx.attr.top + " -o " + sim_bin.path + " " + " ".join(src_paths)
    ctx.actions.run_shell(
        inputs = src_files,
        outputs = [sim_bin],
        command = cmd_compile,
        mnemonic = "IverilogCompileTest",
    )
    
    if ctx.attr.waveform:
        vcd_name = ctx.attr.waveform if ctx.attr.waveform.endswith(".vcd") else (ctx.attr.waveform + ".vcd")
        lines = [
            "#!/bin/bash",
            "set -e",
            "vvp " + sim_bin.short_path + " +dump_vcd +vcd=" + vcd_name,
            "if [ -n \"$TEST_UNDECLARED_OUTPUTS_DIR\" ]; then",
            "    if [ -f \"" + vcd_name + "\" ]; then",
            "        cp -f \"" + vcd_name + "\" \"$TEST_UNDECLARED_OUTPUTS_DIR/\"",
            "        echo \"[iverilog_test] Exported waveform to $TEST_UNDECLARED_OUTPUTS_DIR/" + vcd_name + "\"",
            "    fi",
            "fi",
            "if [ -n \"$BUILD_WORKSPACE_DIRECTORY\" ]; then",
            "    if [ -f \"" + vcd_name + "\" ]; then",
            "        cp -f \"" + vcd_name + "\" \"$BUILD_WORKSPACE_DIRECTORY/\"",
            "        echo \"[iverilog_test] Exported waveform to $BUILD_WORKSPACE_DIRECTORY/" + vcd_name + "\"",
            "    fi",
            "fi",
            "",
        ]
        script_content = "\n".join(lines)
    else:
        lines = [
            "#!/bin/bash",
            "set -e",
            "vvp " + sim_bin.short_path,
            "",
        ]
        script_content = "\n".join(lines)

    ctx.actions.write(
        output = test_sh,
        content = script_content,
        is_executable = True,
    )
    
    return [
        DefaultInfo(
            executable = test_sh,
            runfiles = ctx.runfiles(files = [sim_bin]),
        ),
    ]

iverilog_test = rule(
    implementation = _iverilog_test_impl,
    test = True,
    attrs = {
        "srcs": attr.label_list(mandatory = True, allow_files = [".v", ".sv"]),
        "top": attr.string(mandatory = True),
        "waveform": attr.string(default = ""),
    },
)
