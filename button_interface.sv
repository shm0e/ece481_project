`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 06:31:21 PM
// Design Name: 
// Module Name: button_interface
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

module button_interface #(
    parameter integer CLK_FREQ = 100_000_000,
    parameter integer DEBOUNCE_MS = 10
)(
    input  logic clk,
    input  logic rst,
    input  logic button_raw,

    output logic button_stable,
    output logic button_pulse
);

    localparam integer DEBOUNCE_CYCLES =
        (CLK_FREQ / 1000) * DEBOUNCE_MS;

    localparam integer COUNT_WIDTH =
        (DEBOUNCE_CYCLES <= 1) ?
        1 : $clog2(DEBOUNCE_CYCLES);

    (* ASYNC_REG = "TRUE" *) logic sync_ff1;
    (* ASYNC_REG = "TRUE" *) logic sync_ff2;

    logic [COUNT_WIDTH-1:0] debounce_count;

    logic button_previous;


    always_ff @(posedge clk) begin
        if (rst) begin
            sync_ff1 <= 1'b0;
            sync_ff2 <= 1'b0;
        end
        else begin
            sync_ff1 <= button_raw;
            sync_ff2 <= sync_ff1;
        end
    end


    always_ff @(posedge clk) begin
        if (rst) begin
            button_stable  <= 1'b0;
            debounce_count <= '0;
        end
        else begin

            if (sync_ff2 == button_stable) begin
                debounce_count <= '0;
            end

            else if (
                debounce_count == DEBOUNCE_CYCLES - 1
            ) begin
                button_stable  <= sync_ff2;
                debounce_count <= '0;
            end

            else begin
                debounce_count <= debounce_count + 1'b1;
            end

        end
    end


    always_ff @(posedge clk) begin
        if (rst)
            button_previous <= 1'b0;
        else
            button_previous <= button_stable;
    end

    assign button_pulse =
        button_stable && !button_previous;

endmodule
