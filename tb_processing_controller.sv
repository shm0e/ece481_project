`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 05:37:17 PM
// Design Name: 
// Module Name: tb_processing_controller
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module tb_processing_controller;

    logic clk;
    logic rst;

    logic       start;
    logic [3:0] start_addr;
    logic [3:0] length;
    logic [1:0] mode;

    logic rom_valid;
    logic rom_done;

    logic       rom_start;
    logic [3:0] rom_start_addr;
    logic [4:0] rom_length;

    logic       init;
    logic       process_en;
    logic       result_en;
    logic [1:0] processing_mode;

    logic busy;
    logic done;

    processing_controller dut (
        .clk             (clk),
        .rst             (rst),
        .start           (start),
        .start_addr      (start_addr),
        .length          (length),
        .mode            (mode),
        .rom_valid       (rom_valid),
        .rom_done        (rom_done),
        .rom_start       (rom_start),
        .rom_start_addr  (rom_start_addr),
        .rom_length      (rom_length),
        .init            (init),
        .process_en      (process_en),
        .result_en       (result_en),
        .processing_mode (processing_mode),
        .busy            (busy),
        .done            (done)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic tick;
        @(posedge clk);
        #1;
    endtask

    task automatic check(
        input logic condition,
        input string test_name
    );
        if (condition !== 1'b1)
            $fatal(1, "FAIL: %s", test_name);
        else
            $display("PASS: %s", test_name);
    endtask

    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout");
    end

    initial begin

        rst        = 1'b1;
        start      = 1'b0;
        start_addr = 4'd0;
        length     = 4'd0;
        mode       = 2'b00;
        rom_valid  = 1'b0;
        rom_done   = 1'b0;

        // TEST 1: Reset
        repeat (2) tick();

        check(
            !busy && !done && !init &&
            !rom_start && !process_en &&
            !result_en,
            "Reset returns controller to idle"
        );

        @(negedge clk);
        rst = 1'b0;

        // TEST 2: Start first transaction

        start_addr = 4'd2;
        length     = 4'd2;
        mode       = 2'b00;
        start      = 1'b1;

        tick();

        check(busy && init,
              "Start accepted and INIT entered");

        check(rom_start_addr == 4'd2,
              "Starting address captured");

        check(rom_length == 5'd3,
              "Length decoded correctly");

        check(processing_mode == 2'b00,
              "SUM mode captured");

        check(!rom_start && !process_en &&
              !result_en && !done,
              "Only initialization is enabled");

        // TEST 3: Start ROM streamer
        @(negedge clk);
        start = 1'b0;

        tick();

        check(busy && rom_start && !init,
              "ROM start pulse generated");

        // TEST 4: Enter PROCESS state
        tick();

        check(busy && !rom_start && !process_en,
              "Waiting for valid ROM data");

        // TEST 5: First valid ROM value
        @(negedge clk);
        rom_valid = 1'b1;
        #1;

        check(process_en,
              "Valid ROM data enables processing");

        tick();

        @(negedge clk);
        rom_valid = 1'b0;
        #1;

        check(!process_en,
              "Invalid ROM data disables processing");

        // TEST 6: Change configuration while busy
        start_addr = 4'd10;
        length     = 4'd15;
        mode       = 2'b10;

        start = 1'b1;

        tick();

        check(busy && !init && !rom_start,
              "Additional start ignored while busy");

        check(rom_start_addr == 4'd2,
              "Address retained while busy");

        check(rom_length == 5'd3,
              "Length retained while busy");

        check(processing_mode == 2'b00,
              "Mode retained while busy");

        @(negedge clk);
        start = 1'b0;

        // TEST 7: Second valid ROM value
        rom_valid = 1'b1;
        #1;

        check(process_en,
              "Second valid value enables processing");

        tick();

        @(negedge clk);
        rom_valid = 1'b0;

        tick();

        @(negedge clk);
        rom_valid = 1'b1;
        #1;

        check(process_en,
              "Third valid value enables processing");

        tick();

        // TEST 8: ROM streamer completion
        @(negedge clk);
        rom_valid = 1'b0;
        rom_done  = 1'b1;

        tick();

        check(busy && result_en &&
              !process_en && !done,
              "Final result storage enabled");

        // TEST 9: Transaction completion
        @(negedge clk);
        rom_done = 1'b0;

        tick();

        check(done && !busy && !result_en,
              "Transaction completed");

        tick();

        check(!done && !busy,
              "Done pulse lasts one clock cycle");

        // TEST 10: Second transaction

        @(negedge clk);
        start_addr = 4'd15;
        length     = 4'd0;
        mode       = 2'b10;
        start      = 1'b1;

        tick();

        check(busy && init,
              "Second transaction accepted");

        check(rom_start_addr == 4'd15,
              "New starting address captured");

        check(rom_length == 5'd1,
              "Minimum length boundary");

        check(processing_mode == 2'b10,
              "MIN mode captured");

        @(negedge clk);
        start = 1'b0;

        tick();

        check(rom_start && busy,
              "Second ROM start pulse");

        tick();

        @(negedge clk);
        rom_valid = 1'b1;
        #1;

        check(process_en,
              "Single-value processing enabled");

        tick();

        @(negedge clk);
        rom_valid = 1'b0;
        rom_done  = 1'b1;

        tick();

        check(result_en && busy,
              "Second result storage enabled");

        @(negedge clk);
        rom_done = 1'b0;

        tick();

        check(done && !busy,
              "Second transaction completed");

        tick();

        check(!done && !busy,
              "Controller ready for another transaction");

        // TEST 11: Maximum length boundary

        @(negedge clk);
        start_addr = 4'd0;
        length     = 4'd15;
        mode       = 2'b11;
        start      = 1'b1;

        tick();

        check(rom_length == 5'd16,
              "Maximum length boundary");

        check(processing_mode == 2'b11,
              "XOR mode captured");

        @(negedge clk);
        start = 1'b0;

        tick();
        tick();

        check(busy,
              "Third transaction in progress");

        // TEST 12: Reset during transaction
        @(negedge clk);
        rst = 1'b1;

        tick();

        check(
            !busy && !done && !init &&
            !rom_start && !process_en &&
            !result_en,
            "Reset interrupts active transaction"
        );

        check(rom_start_addr == 4'd0 &&
              rom_length == 5'd1 &&
              processing_mode == 2'b00,
              "Configuration registers reset");

        @(negedge clk);
        rst = 1'b0;

        tick();

        check(!busy && !done,
              "Controller remains idle after reset");

        // Successful completion
        $display("--------------------------------");
        $display("ALL CONTROLLER TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

endmodule
