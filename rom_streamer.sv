`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 08:19:40 AM
// Design Name: 
// Module Name: rom_streamer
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


module rom_streamer (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,
    input  logic [3:0] start_addr,
    input  logic [4:0] length,

    output logic [7:0] data_out,
    output logic       valid,
    output logic       busy,
    output logic       done
);

    typedef enum logic [2:0] {
        IDLE,
        READ,
        WAIT_DATA,
        OUTPUT,
        DONE
    } state_t;

    state_t state;

    logic [3:0] addr_reg;
    logic [4:0] remaining;

    // ROM output
    logic [7:0] rom_data;

    project_rom rom_inst (
        .clka  (clk),
        .ena   (1'b1),
        .addra (addr_reg),
        .douta (rom_data)
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            state     <= IDLE;
            addr_reg  <= 4'd0;
            remaining <= 5'd0;
            data_out  <= 8'd0;
            valid     <= 1'b0;
            busy      <= 1'b0;
            done      <= 1'b0;
        end
        else begin

            valid <= 1'b0;
            done  <= 1'b0;

            case (state)

                IDLE: begin
                    busy <= 1'b0;

                    if (start) begin
                        addr_reg  <= start_addr;
                        remaining <= length;
                        busy      <= 1'b1;
                        state     <= READ;
                    end
                end

                READ: begin

                    state <= WAIT_DATA;
                end

                WAIT_DATA: begin

                    state <= OUTPUT;
                end

                OUTPUT: begin

                    data_out <= rom_data;
                    valid    <= 1'b1;

                    if (remaining == 5'd1) begin

                        remaining <= 5'd0;
                        state     <= DONE;
                    end
                    else begin

                        remaining <= remaining - 1'b1;
                        addr_reg  <= addr_reg + 1'b1;
                        state     <= READ;
                    end
                end

                DONE: begin
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                    busy  <= 1'b0;
                end

            endcase
        end
    end

endmodule

