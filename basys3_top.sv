`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 06:32:17 PM
// Design Name: 
// Module Name: basys3_top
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

module basys3_top #(
    parameter integer CLK_FREQ = 100_000_000,
    parameter integer DEBOUNCE_MS = 10,
    parameter integer BUSY_LED_MS = 500
)(
    input  logic        clk,

    input  logic        btnC,
    input  logic        btnU,

    input  logic [15:0] sw,

    output logic [15:0] led
);

    logic [3:0] startup_reg = 4'b1111;
    logic startup_reset;

    logic reset_stable;
    logic start_pulse;
    logic rst;

    (* ASYNC_REG = "TRUE" *)
    logic [9:0] sw_sync1;

    (* ASYNC_REG = "TRUE" *)
    logic [9:0] sw_sync2;

    logic [3:0] start_addr;
    logic [3:0] length;
    logic [1:0] mode;

    logic        busy;
    logic        done;
    logic [11:0] result;

    logic done_latched;

    localparam integer BUSY_LED_CYCLES =
        (CLK_FREQ / 1000) * BUSY_LED_MS;

    localparam integer BUSY_COUNT_WIDTH =
        (BUSY_LED_CYCLES <= 1) ?
        1 : $clog2(BUSY_LED_CYCLES + 1);

    logic [BUSY_COUNT_WIDTH-1:0] busy_led_count;

    always_ff @(posedge clk) begin
        startup_reg <= {startup_reg[2:0], 1'b0};
    end

    assign startup_reset = |startup_reg;

    button_interface #(
        .CLK_FREQ    (CLK_FREQ),
        .DEBOUNCE_MS (DEBOUNCE_MS)
    ) reset_button_inst (
        .clk           (clk),
        .rst           (startup_reset),
        .button_raw    (btnU),
        .button_stable (reset_stable),
        .button_pulse  ()
    );

    assign rst = startup_reset | reset_stable;

    button_interface #(
        .CLK_FREQ    (CLK_FREQ),
        .DEBOUNCE_MS (DEBOUNCE_MS)
    ) start_button_inst (
        .clk           (clk),
        .rst           (rst),
        .button_raw    (btnC),
        .button_stable (),
        .button_pulse  (start_pulse)
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            sw_sync1 <= 10'd0;
            sw_sync2 <= 10'd0;
        end
        else begin
            sw_sync1 <= sw[9:0];
            sw_sync2 <= sw_sync1;
        end
    end

    assign start_addr = sw_sync2[3:0];
    assign length     = sw_sync2[7:4];
    assign mode       = sw_sync2[9:8];
    
    processing_top processing_inst (
        .clk        (clk),
        .rst        (rst),

        .start      (start_pulse),
        .start_addr (start_addr),
        .length     (length),
        .mode       (mode),

        .busy       (busy),
        .done       (done),
        .result     (result)
    );


    always_ff @(posedge clk) begin
        if (rst)
            done_latched <= 1'b0;

        else if (done)
            done_latched <= 1'b1;

        else if (busy)
            done_latched <= 1'b0;
    end

    always_ff @(posedge clk) begin
        if (rst)
            busy_led_count <= '0;

        else if (busy)
            busy_led_count <=
                BUSY_COUNT_WIDTH'(BUSY_LED_CYCLES);

        else if (busy_led_count != '0)
            busy_led_count <= busy_led_count - 1'b1;
    end

    assign led[11:0]  = result;
    assign led[13:12] = 2'b00;

    assign led[14] =
        busy || (busy_led_count != '0);

    assign led[15] = done_latched;

endmodule

