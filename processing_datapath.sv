`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 02:54:50 PM
// Design Name: 
// Module Name: processing_datapath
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

module processing_datapath (
    input  logic        clk,
    input  logic        rst,

    // Control signals
    input  logic        init,
    input  logic        process_en,
    input  logic        result_en,

    // Processing configuration and data
    input  logic [1:0]  mode,
    input  logic [7:0]  data_in,

    // Intermediate and final results
    output logic [11:0] accumulator,
    output logic [11:0] result
);

    // Processing mode definitions
    localparam logic [1:0] MODE_SUM = 2'b00;
    localparam logic [1:0] MODE_MAX = 2'b01;
    localparam logic [1:0] MODE_MIN = 2'b10;
    localparam logic [1:0] MODE_XOR = 2'b11;

    // Extend incoming data to accumulator width
    logic [11:0] extended_data;

    assign extended_data = {4'b0000, data_in};

    // Accumulator register and processing logic
    always_ff @(posedge clk) begin
        if (rst) begin
            accumulator <= 12'd0;
        end
        else if (init) begin

            // Initialize based on selected mode
            if (mode == MODE_MIN)
                accumulator <= 12'd255;
            else
                accumulator <= 12'd0;

        end
        else if (process_en) begin

            case (mode)

                MODE_SUM: begin
                    accumulator <= accumulator
                                 + extended_data;
                end

                MODE_MAX: begin
                    if (extended_data > accumulator)
                        accumulator <= extended_data;
                end

                MODE_MIN: begin
                    if (extended_data < accumulator)
                        accumulator <= extended_data;
                end

                MODE_XOR: begin
                    accumulator <= accumulator
                                 ^ extended_data;
                end

                default: begin
                    accumulator <= accumulator;
                end

            endcase
        end
    end

    // Final result register
    always_ff @(posedge clk) begin
        if (rst)
            result <= 12'd0;
        else if (result_en)
            result <= accumulator;
    end

endmodule

