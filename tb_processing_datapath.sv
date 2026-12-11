`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 03:03:41 PM
// Design Name: 
// Module Name: tb_processing_datapath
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

module tb_processing_datapath;

    logic clk;
    logic rst;

    logic init;
    logic process_en;
    logic result_en;

    logic [1:0] mode;
    logic [7:0] data_in;

    logic [11:0] accumulator;
    logic [11:0] result;

    localparam logic [1:0] MODE_SUM = 2'b00;
    localparam logic [1:0] MODE_MAX = 2'b01;
    localparam logic [1:0] MODE_MIN = 2'b10;
    localparam logic [1:0] MODE_XOR = 2'b11;

    processing_datapath dut (
        .clk         (clk),
        .rst         (rst),
        .init        (init),
        .process_en  (process_en),
        .result_en   (result_en),
        .mode        (mode),
        .data_in     (data_in),
        .accumulator (accumulator),
        .result      (result)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic initialize_mode(
        input logic [1:0] selected_mode
    );
        @(negedge clk);
        mode = selected_mode;
        init = 1'b1;

        @(negedge clk);
        init = 1'b0;
    endtask

    task automatic process_value(
        input logic [7:0] value
    );
        @(negedge clk);
        data_in = value;
        process_en = 1'b1;

        @(negedge clk);
        process_en = 1'b0;
    endtask

    // Store accumulator in final result register
    task automatic store_result;
        @(negedge clk);
        result_en = 1'b1;

        @(negedge clk);
        result_en = 1'b0;
    endtask

    task automatic check_value(
        input logic [11:0] actual,
        input logic [11:0] expected,
        input string test_name
    );
        if (actual !== expected)
            $fatal(1,
                "FAIL: %s | Expected=%h Actual=%h",
                test_name, expected, actual);
        else
            $display(
                "PASS: %s | Result=%h",
                test_name, actual);
    endtask

    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout");
    end

    initial begin

        rst        = 1'b1;
        init       = 1'b0;
        process_en = 1'b0;
        result_en  = 1'b0;
        mode       = MODE_SUM;
        data_in    = 8'd0;

        // TEST 1: Reset
        repeat (2) @(negedge clk);
        rst = 1'b0;

        check_value(accumulator, 12'h000,
                    "Accumulator reset");

        check_value(result, 12'h000,
                    "Result reset");

        // TEST 2: Sum
        initialize_mode(MODE_SUM);

        process_value(8'hF0);
        process_value(8'h0F);
        process_value(8'h81);

        check_value(accumulator, 12'h180,
                    "Sum accumulator");

        store_result();

        check_value(result, 12'h180,
                    "Sum result");

        // TEST 3: Maximum
        initialize_mode(MODE_MAX);

        check_value(result, 12'h180,
                    "Result retention");

        process_value(8'hF0);
        process_value(8'h0F);
        process_value(8'h81);

        store_result();

        check_value(result, 12'h0F0,
                    "Maximum result");

        // TEST 4: Minimum
        initialize_mode(MODE_MIN);

        check_value(accumulator, 12'h0FF,
                    "Minimum initialization");

        process_value(8'hF0);
        process_value(8'h0F);
        process_value(8'h81);

        store_result();

        check_value(result, 12'h00F,
                    "Minimum result");

        // TEST 5: XOR checksum
        initialize_mode(MODE_XOR);

        process_value(8'hF0);
        process_value(8'h0F);
        process_value(8'h81);

        store_result();

        check_value(result, 12'h07E,
                    "XOR checksum");

        // TEST 6: Processing disabled
        initialize_mode(MODE_SUM);

        process_value(8'h42);

        @(negedge clk);
        data_in = 8'hFF;

        repeat (3) @(negedge clk);

        check_value(accumulator, 12'h042,
                    "Processing disabled");

        check_value(result, 12'h07E,
                    "Result enable disabled");

        // TEST 7: Maximum possible sum
        initialize_mode(MODE_SUM);

        repeat (16)
            process_value(8'hFF);

        store_result();

        check_value(result, 12'hFF0,
                    "Maximum possible sum");

        // TEST 8: Minimum boundary
        initialize_mode(MODE_MIN);

        process_value(8'hFF);
        process_value(8'h00);

        store_result();

        check_value(result, 12'h000,
                    "Minimum boundary");

        // TEST 9: Maximum boundary
        initialize_mode(MODE_MAX);

        process_value(8'h00);
        process_value(8'hFF);

        store_result();

        check_value(result, 12'h0FF,
                    "Maximum boundary");

        // TEST 10: Reset during processing
        initialize_mode(MODE_SUM);

        process_value(8'hA5);

        @(negedge clk);
        rst = 1'b1;

        @(negedge clk);
        rst = 1'b0;

        check_value(accumulator, 12'h000,
                    "Reset during processing");

        check_value(result, 12'h000,
                    "Reset clears final result");

        $display("--------------------------------");
        $display("ALL DATAPATH TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

endmodule
