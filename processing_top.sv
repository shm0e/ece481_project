`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/03/2026 05:42:08 PM
// Design Name: 
// Module Name: processing_top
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

module processing_top (
    input  logic        clk,
    input  logic        rst,

    // External command and configuration
    input  logic        start,
    input  logic [3:0]  start_addr,
    input  logic [3:0]  length,
    input  logic [1:0]  mode,

    // System outputs
    output logic        busy,
    output logic        done,
    output logic [11:0] result
);

    // Controller-to-ROM streamer signals
    logic       rom_start;
    logic [3:0] rom_start_addr;
    logic [4:0] rom_length;

    // ROM streamer output signals
    logic [7:0] rom_data;
    logic       rom_valid;
    logic       rom_busy;
    logic       rom_done;

    // Controller-to-datapath signals
    logic       init;
    logic       process_en;
    logic       result_en;
    logic [1:0] processing_mode;

    // Internal datapath signal
    logic [11:0] accumulator;


    // Processing controller instance
    processing_controller controller_inst (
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


    // ROM streamer instance
    rom_streamer streamer_inst (
        .clk        (clk),
        .rst        (rst),

        .start      (rom_start),
        .start_addr (rom_start_addr),
        .length     (rom_length),

        .data_out   (rom_data),
        .valid      (rom_valid),
        .busy       (rom_busy),
        .done       (rom_done)
    );


    // Processing datapath instance
    processing_datapath datapath_inst (
        .clk         (clk),
        .rst         (rst),

        .init        (init),
        .process_en  (process_en),
        .result_en   (result_en),

        .mode        (processing_mode),
        .data_in     (rom_data),

        .accumulator (accumulator),
        .result      (result)
    );

endmodule
