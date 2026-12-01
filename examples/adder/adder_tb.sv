`timescale 1ns / 1ps

module adder_tb;

  reg clk;
  reg rst;

  // Channel A
  reg [31:0] ch_a_data;
  reg        ch_a_vld;
  wire       ch_a_rdy;

  // Channel B
  reg [31:0] ch_b_data;
  reg        ch_b_vld;
  wire       ch_b_rdy;

  // Channel Out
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

  // Clock generation: 100MHz (period = 10ns)
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  integer errors = 0;
  integer test_count = 0;

  // Task to send on Channel A
  task send_a(input [31:0] val);
    begin
      @(posedge clk);
      ch_a_data <= val;
      ch_a_vld  <= 1'b1;
      @(posedge clk);
      while (!ch_a_rdy) @(posedge clk);
      ch_a_vld  <= 1'b0;
      ch_a_data <= 32'hx;
    end
  endtask

  // Task to send on Channel B
  task send_b(input [31:0] val);
    begin
      @(posedge clk);
      ch_b_data <= val;
      ch_b_vld  <= 1'b1;
      @(posedge clk);
      while (!ch_b_rdy) @(posedge clk);
      ch_b_vld  <= 1'b0;
      ch_b_data <= 32'hx;
    end
  endtask

  // Task to receive and check Channel Out
  task recv_and_check(input [31:0] expected_sum);
    begin
      ch_out_rdy <= 1'b1;
      @(posedge clk);
      while (!ch_out_vld) @(posedge clk);
      test_count = test_count + 1;
      if (ch_out_data !== expected_sum) begin
        $display("[FAIL] Test %0d: Expected %0d (0x%08h), Got %0d (0x%08h)", 
                 test_count, expected_sum, expected_sum, ch_out_data, ch_out_data);
        errors = errors + 1;
      end else begin
        $display("[PASS] Test %0d: Got expected sum %0d (0x%08h)", test_count, ch_out_data, ch_out_data);
      end
      @(posedge clk);
      ch_out_rdy <= 1'b0;
    end
  endtask

  // String variable for VCD dump filename if passed via +vcd=<name>
  reg [1023:0] vcd_file_str;

  initial begin
    // Only dump waveform if explicitly requested via +vcd=<filename> or +dump_vcd
    if ($value$plusargs("vcd=%s", vcd_file_str)) begin
      $dumpfile(vcd_file_str);
      $dumpvars(0, adder_tb);
    end else if ($test$plusargs("dump_vcd")) begin
      $dumpfile("adder_tb.vcd");
      $dumpvars(0, adder_tb);
    end

    // Initial reset
    rst        = 1'b1;
    ch_a_data  = 32'h0;
    ch_a_vld   = 1'b0;
    ch_b_data  = 32'h0;
    ch_b_vld   = 1'b0;
    ch_out_rdy = 1'b0;

    repeat (5) @(posedge clk);
    rst = 1'b0;
    repeat (2) @(posedge clk);

    $display("=== Starting Test 1: Synchronized Simple Addition ===");
    fork
      send_a(32'd15);
      send_b(32'd25);
      recv_and_check(32'd40);
    join

    repeat (2) @(posedge clk);

    $display("=== Starting Test 2: Channel A arrives before Channel B ===");
    fork
      begin
        send_a(32'd100);
      end
      begin
        repeat (3) @(posedge clk);
        send_b(32'd250);
      end
      recv_and_check(32'd350);
    join

    repeat (2) @(posedge clk);

    $display("=== Starting Test 3: Channel B arrives before Channel A ===");
    fork
      begin
        repeat (3) @(posedge clk);
        send_a(32'd1000);
      end
      begin
        send_b(32'd2000);
      end
      recv_and_check(32'd3000);
    join

    repeat (2) @(posedge clk);

    $display("=== Starting Test 4: Backpressure (Consumer delays ready) ===");
    fork
      send_a(32'd50);
      send_b(32'd50);
      begin
        // Consumer waits 5 cycles before asserting ch_out_rdy
        repeat (5) @(posedge clk);
        recv_and_check(32'd100);
      end
    join

    repeat (2) @(posedge clk);

    $display("=== Starting Test 5: Boundary & Negative Values ===");
    fork
      send_a(-32'd10);
      send_b(32'd30);
      recv_and_check(32'd20);
    join

    repeat (5) @(posedge clk);

    $display("========================================");
    if (errors == 0) begin
      $display("[ALL TESTS PASSED] Total tests: %0d", test_count);
    end else begin
      $display("[TEST FAILED] Total errors: %0d / %0d", errors, test_count);
    end
    $display("========================================");

    $finish;
  end

endmodule
