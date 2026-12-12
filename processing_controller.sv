`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 05:31:27 PM
// Design Name: 
// Module Name: processing_controller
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

module processing_controller (
    input  logic       clk,
    input  logic       rst,

    input  logic       start,
    input  logic [3:0] start_addr,
    input  logic [3:0] length,
    input  logic [1:0] mode,

    input  logic       rom_valid,
    input  logic       rom_done,

    output logic       rom_start,
    output logic [3:0] rom_start_addr,
    output logic [4:0] rom_length,

    output logic       init,
    output logic       process_en,
    output logic       result_en,
    output logic [1:0] processing_mode,

    output logic       busy,
    output logic       done
);

    typedef enum logic [2:0] {
        IDLE,
        INIT,
        START_ROM,
        PROCESS,
        STORE_RESULT,
        DONE
    } state_t;

    state_t state;
    state_t next_state;

    logic [3:0] addr_reg;
    logic [4:0] length_reg;
    logic [1:0] mode_reg;

    assign rom_start_addr  = addr_reg;
    assign rom_length      = length_reg;
    assign processing_mode = mode_reg;

    always_ff @(posedge clk) begin
        if (rst) begin
            state      <= IDLE;
            addr_reg   <= 4'd0;
            length_reg <= 5'd1;
            mode_reg   <= 2'b00;
        end
        else begin
            state <= next_state;

            if ((state == IDLE) && start) begin
                addr_reg   <= start_addr;
                length_reg <= {1'b0, length} + 5'd1;
                mode_reg   <= mode;
            end
        end
    end

    always_comb begin

        next_state = state;

        rom_start  = 1'b0;
        init       = 1'b0;
        process_en = 1'b0;
        result_en  = 1'b0;
        busy       = 1'b0;
        done       = 1'b0;

        case (state)

            IDLE: begin
                if (start)
                    next_state = INIT;
            end

            INIT: begin
                busy = 1'b1;
                init = 1'b1;

                next_state = START_ROM;
            end

            START_ROM: begin
                busy      = 1'b1;
                rom_start = 1'b1;

                next_state = PROCESS;
            end

            PROCESS: begin
                busy = 1'b1;

                process_en = rom_valid;

                if (rom_done)
                    next_state = STORE_RESULT;
            end

            STORE_RESULT: begin
                busy      = 1'b1;
                result_en = 1'b1;

                next_state = DONE;
            end

            DONE: begin
                done = 1'b1;

                next_state = IDLE;
            end

            default: begin
                next_state = IDLE;
            end

        endcase
    end

endmodule

