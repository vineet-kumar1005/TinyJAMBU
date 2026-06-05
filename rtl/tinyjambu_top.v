`timescale 1ns / 1ps

module tinyjambu_top (
    input  wire         clk,
    input  wire         rst,

    // External Interface Handshaking
    input  wire         start,       
    input  wire         data_valid,  
    output wire         ready,       
    output wire         out_valid,   

    // External Configuration Signals
    input  wire         has_ad,      
    input  wire         has_pt,      
    input  wire         is_last_blk, 
    input  wire [1:0]   valid_bytes, 

    // Data Inputs
    input  wire [127:0] key_in,      
    input  wire [31:0]  data_in,     

    // Data Outputs
    output wire [31:0]  cipher_out,  
    output wire [31:0]  tag_out      
);

    wire       load_key;
    wire       xor_frame;
    wire       shift_en;
    wire       xor_data;
    wire [2:0] frame_bits;

    tinyjambu_datapath datapath_inst (
        .clk(clk),
        .rst(rst),
        .load_key(load_key),
        .xor_frame(xor_frame),
        .shift_en(shift_en),
        .xor_data(xor_data),
        .is_last_blk(is_last_blk),
        .valid_bytes(valid_bytes),
        .key_in(key_in),
        .frame_bits(frame_bits),
        .data_in(data_in),
        .cipher_out(cipher_out),
        .tag_out(tag_out)
    );

    tinyjambu_ctrl ctrl_inst (
        .clk(clk),
        .rst(rst),
        .start(start),
        .data_valid(data_valid),
        .has_ad(has_ad),
        .has_pt(has_pt),
        .is_last_blk(is_last_blk),
        .ready(ready),
        .out_valid(out_valid),
        .load_key(load_key),
        .xor_frame(xor_frame),
        .shift_en(shift_en),
        .xor_data(xor_data),
        .frame_bits(frame_bits)
    );
endmodule