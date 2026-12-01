`timescale 1ps/1ps

module mac_fixed_tb;
  reg clk;
  reg rst;
  reg [31:0] ch_a_data;
  reg ch_a_vld;
  reg [31:0] ch_b_data;
  reg ch_b_vld;
  reg ch_out_rdy;

  wire ch_a_rdy;
  wire ch_b_rdy;
  wire [31:0] ch_out_data;
  wire ch_out_vld;

  mac_proc_proc dut (
    .clk(clk),
    .rst(rst),
    .ch_a_data(ch_a_data),
    .ch_a_vld(ch_a_vld),
    .ch_b_data(ch_b_data),
    .ch_b_vld(ch_b_vld),
    .ch_out_rdy(ch_out_rdy),
    .ch_a_rdy(ch_a_rdy),
    .ch_b_rdy(ch_b_rdy),
    .ch_out_data(ch_out_data),
    .ch_out_vld(ch_out_vld)
  );

  always #500 clk = ~clk;

  initial begin
    #100000;
    $display("[TIMEOUT] Testbench timed out!");
    $finish(1);
  end

  integer recv_count = 0;
  reg [31:0] recv_history [0:15];
  always @(posedge clk) begin
    if (!rst && ch_out_vld && ch_out_rdy) begin
      recv_history[recv_count] <= ch_out_data;
      $display("[TB RECV] Transaction #%0d: raw = %0d (0x%08x) at time %0t", recv_count, ch_out_data, ch_out_data, $time);
      recv_count <= recv_count + 1;
    end
  end

  task send_pair(input [31:0] a, input [31:0] b);
    begin
      @(posedge clk);
      ch_a_data <= a;
      ch_b_data <= b;
      ch_a_vld  <= 1'b1;
      ch_b_vld  <= 1'b1;
      @(posedge clk);
      while (!(ch_a_rdy && ch_b_rdy)) @(posedge clk);
      ch_a_vld  <= 1'b0;
      ch_b_vld  <= 1'b0;
    end
  endtask

  initial begin
    clk = 0;
    rst = 1;
    ch_a_data = 0;
    ch_a_vld = 0;
    ch_b_data = 0;
    ch_b_vld = 0;
    ch_out_rdy = 1;

    #2000;
    @(posedge clk);
    rst = 0;
    @(posedge clk);

    // Test 1: 1.0 (256) * 0.5 (128) = 0.5 -> 2097152
    send_pair(32'd256, 32'd128);
    #4000;

    // Test 2: 0.5 (128) * 0.5 (128) = 0.25 -> total 0.75 -> 3145728
    send_pair(32'd128, 32'd128);
    #4000;

    while (recv_count < 2) @(posedge clk);

    if (recv_history[0] !== 32'd2097152) begin
      $display("[FAIL] Tx 0 mismatch: %0d", recv_history[0]);
      $finish(1);
    end
    if (recv_history[1] !== 32'd3145728) begin
      $display("[FAIL] Tx 1 mismatch: %0d", recv_history[1]);
      $finish(1);
    end

    $display("=================================================");
    $display("[ALL TESTS PASSED] FixedPoint MAC test PASSED successfully!");
    $display("=================================================");
    #2000;
    $finish(0);
  end
endmodule
