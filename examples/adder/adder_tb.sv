`timescale 1ps/1ps

module adder_tb;

  reg clk;
  reg rst;

  // Channel A (ac_fixed<10, 2, true>, Q2.8)
  reg [31:0] ch_a_data;
  reg        ch_a_vld;
  wire       ch_a_rdy;

  // Channel B (ac_fixed<10, 2, true>, Q2.8)
  reg [31:0] ch_b_data;
  reg        ch_b_vld;
  wire       ch_b_rdy;

  // Channel Out (ac_fixed<11, 2, true>, Q2.9)
  wire [31:0] ch_out_data;
  wire        ch_out_vld;
  reg         ch_out_rdy;

  // Instantiate DUT
  adder_proc dut (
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

  // Watchdog timer (50ns / 50000ps)
  initial begin
    #100000;
    $display("[TIMEOUT] Testbench timed out!");
    $finish(1);
  end

  // Parallel output collector
  integer recv_count = 0;
  reg [31:0] recv_history [0:15];
  always @(posedge clk) begin
    if (!rst && ch_out_vld && ch_out_rdy) begin
      recv_history[recv_count] <= ch_out_data;
      $display("[TB RECV] Transaction #%0d received: raw = %0d (0x%08x) at time %0t", recv_count, ch_out_data, ch_out_data, $time);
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

    // Test 1: a = 0.5 (raw: 128), b = 0.5 (raw: 128)
    // a + b = 1.0 -> in Q2.9 (ac_fixed<11, 2, true>): 1.0 * 2^9 = 512
    $display("=== Starting Test 1: 0.5 + 0.5 ===");
    send_pair(32'd128, 32'd128);
    #3000;

    // Test 2: a = 1.0 (raw: 256), b = 0.5 (raw: 128)
    // a + b = 1.5 -> in Q2.9: 1.5 * 2^9 = 768
    $display("=== Starting Test 2: 1.0 + 0.5 ===");
    send_pair(32'd256, 32'd128);
    #3000;

    // Test 3: a = 0.25 (raw: 64), b = 0.5 (raw: 128)
    // a + b = 0.75 -> in Q2.9: 0.75 * 2^9 = 384
    $display("=== Starting Test 3: 0.25 + 0.5 ===");
    send_pair(32'd64, 32'd128);
    #3000;

    // Test 4: a = -0.5 (10-bit raw: -128 = 0x380), b = 0.5 (raw: 128)
    // a + b = 0.0 -> in Q2.9: 0
    $display("=== Starting Test 4: (-0.5) + 0.5 ===");
    send_pair(32'h00000380, 32'd128);
    #3000;

    while (recv_count < 4) @(posedge clk);

    if (recv_history[0] !== 32'd512) begin
      $display("[FAIL] Test 1 mismatch! Expected 512, got %0d", recv_history[0]);
      $finish(1);
    end
    $display("[PASS] Test 1: 0.5 + 0.5 = 1.0 (raw: %0d)", recv_history[0]);

    if (recv_history[1] !== 32'd768) begin
      $display("[FAIL] Test 2 mismatch! Expected 768, got %0d", recv_history[1]);
      $finish(1);
    end
    $display("[PASS] Test 2: 1.0 + 0.5 = 1.5 (raw: %0d)", recv_history[1]);

    if (recv_history[2] !== 32'd384) begin
      $display("[FAIL] Test 3 mismatch! Expected 384, got %0d", recv_history[2]);
      $finish(1);
    end
    $display("[PASS] Test 3: 0.25 + 0.5 = 0.75 (raw: %0d)", recv_history[2]);

    if (recv_history[3] !== 32'd0) begin
      $display("[FAIL] Test 4 mismatch! Expected 0, got %0d", recv_history[3]);
      $finish(1);
    end
    $display("[PASS] Test 4: (-0.5) + 0.5 = 0.0 (raw: %0d)", recv_history[3]);

    $display("========================================");
    $display("[ALL TESTS PASSED] ac_fixed<10, 2> + ac_fixed<10, 2> -> ac_fixed<11, 2> Adder Test PASSED!");
    $display("========================================");
    #2000;
    $finish(0);
  end

endmodule
