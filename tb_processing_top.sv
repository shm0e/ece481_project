`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 05:49:11 PM
// Design Name: 
// Module Name: tb_processing_top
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

module tb_processing_top;

    logic clk;
    logic rst;

    logic       start;
    logic [3:0] start_addr;
    logic [3:0] length;
    logic [1:0] mode;

    logic        busy;
    logic        done;
    logic [11:0] result;

    integer processed_count;
    integer completed_count;

    localparam logic [1:0] MODE_SUM = 2'b00;
    localparam logic [1:0] MODE_MAX = 2'b01;
    localparam logic [1:0] MODE_MIN = 2'b10;
    localparam logic [1:0] MODE_XOR = 2'b11;


    processing_top dut (
        .clk        (clk),
        .rst        (rst),
        .start      (start),
        .start_addr (start_addr),
        .length     (length),
        .mode       (mode),
        .busy       (busy),
        .done       (done),
        .result     (result)
    );


    initial clk = 1'b0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst) begin
            processed_count <= 0;
            completed_count <= 0;
        end
        else begin
            if (dut.init)
                processed_count <= 0;
            else if (dut.process_en)
                processed_count <= processed_count + 1;

            if (done)
                completed_count <= completed_count + 1;
        end
    end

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

    task automatic launch_transaction(
        input logic [3:0] address,
        input logic [3:0] encoded_length,
        input logic [1:0] operation
    );

        @(negedge clk);

        start_addr = address;
        length     = encoded_length;
        mode       = operation;
        start      = 1'b1;

        tick();

        check(busy && !done,
              "Transaction accepted");

        @(negedge clk);
        start = 1'b0;

    endtask

    task automatic verify_completion(
        input logic [11:0] expected_result,
        input integer expected_count,
        input string test_name
    );

        integer cycles;

        cycles = 0;

        while (done !== 1'b1) begin

            tick();
            cycles = cycles + 1;

            if (cycles > 100)
                $fatal(1, "FAIL: Transaction timeout");

            if (done !== 1'b1 && busy !== 1'b1)
                $fatal(1, "FAIL: Busy deasserted early");

        end

        if (result !== expected_result)
            $fatal(1,
                "FAIL: %s | Expected=%03h Actual=%03h",
                test_name, expected_result, result);

        if (processed_count != expected_count)
            $fatal(1,
                "FAIL: %s | Expected count=%0d Actual=%0d",
                test_name, expected_count, processed_count);

        check(!busy && done,
              "Correct completion status");

        $display(
            "PASS: %s | Result=%03h | Values processed=%0d",
            test_name, result, processed_count
        );

        tick();

        check(!done && !busy,
              "Done pulse lasts one clock cycle");

        check(result === expected_result,
              "Completed result retained");

    endtask


    task automatic run_transaction(
        input logic [3:0] address,
        input logic [3:0] encoded_length,
        input logic [1:0] operation,
        input logic [11:0] expected_result,
        input integer expected_count,
        input string test_name
    );

        launch_transaction(
            address,
            encoded_length,
            operation
        );

        verify_completion(
            expected_result,
            expected_count,
            test_name
        );

    endtask


    initial begin
        #20000;
        $fatal(1, "FAIL: Global simulation timeout");
    end


    initial begin

        rst        = 1'b1;
        start      = 1'b0;
        start_addr = 4'd0;
        length     = 4'd0;
        mode       = MODE_SUM;


        // TEST 1: Initial reset
        repeat (2) tick();

        check(!busy && !done &&
              result == 12'h000,
              "Initial reset");

        @(negedge clk);
        rst = 1'b0;


        // TEST 2: Sum
        
        run_transaction(
            4'd2, 4'd2, MODE_SUM,
            12'h180, 3, "SUM operation"
        );


        // TEST 3: Maximum

        run_transaction(
            4'd2, 4'd2, MODE_MAX,
            12'h0F0, 3, "MAX operation"
        );


        // TEST 4: Minimum

        run_transaction(
            4'd2, 4'd2, MODE_MIN,
            12'h00F, 3, "MIN operation"
        );


        // TEST 5: XOR checksum

        run_transaction(
            4'd2, 4'd2, MODE_XOR,
            12'h07E, 3, "XOR operation"
        );


        // TEST 6: Minimum sequence length

        run_transaction(
            4'd15, 4'd0, MODE_SUM,
            12'h0FF, 1, "Minimum length"
        );


        // TEST 7: Maximum sequence length

        run_transaction(
            4'd0, 4'd15, MODE_SUM,
            12'h5dc, 16, "Maximum length"
        );


        // TEST 8: Address wraparound

        run_transaction(
            4'd14, 4'd3, MODE_SUM,
            12'h1E0, 4, "Address wraparound"
        );


        // TESTS 9 AND 10: Change configuration and assert another start while busy

        launch_transaction(
            4'd2, 4'd2, MODE_SUM
        );

        repeat (4) tick();

        @(negedge clk);

        start_addr = 4'd10;
        length     = 4'd15;
        mode       = MODE_MIN;

        start = 1'b1;

        tick();

        check(busy && !done,
              "System remains busy");

        check(dut.rom_start_addr == 4'd2 &&
              dut.rom_length == 5'd3 &&
              dut.processing_mode == MODE_SUM,
              "Configuration retained while busy");

        check(result == 12'h1E0,
              "Previous result retained during processing");

        @(negedge clk);
        start = 1'b0;

        verify_completion(
            12'h180, 3,
            "Busy configuration and start handling"
        );

        repeat (60) begin

            tick();

            if (busy !== 1'b0 ||
                done !== 1'b0 ||
                result !== 12'h180)
                $fatal(1,
                    "FAIL: Unexpected additional transaction");

        end

        check(completed_count == 8,
              "Exactly eight transactions completed");

        $display(
            "PASS: Busy start request was not queued"
        );


        // TEST 11: Reset during active transaction
        launch_transaction(
            4'd0, 4'd15, MODE_SUM
        );

        repeat (8) tick();

        check(busy && processed_count > 0,
              "Processing active before reset");

        @(negedge clk);
        rst = 1'b1;

        tick();

        check(!busy && !done &&
              result == 12'h000 &&
              dut.accumulator == 12'h000,
              "Reset interrupts active transaction");

        @(negedge clk);
        rst = 1'b0;

        repeat (60) begin

            tick();

            if (busy !== 1'b0 ||
                done !== 1'b0 ||
                result !== 12'h000)
                $fatal(1,
                    "FAIL: Transaction resumed after reset");

        end


        // TEST 12: Successful operation after reset
        run_transaction(
            4'd0, 4'd0, MODE_SUM,
            12'h0A5, 1, "Recovery after reset"
        );

        check(completed_count == 1,
              "One transaction completed after reset");


        $display("--------------------------------");
        $display("ALL INTEGRATED SYSTEM TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

endmodule

