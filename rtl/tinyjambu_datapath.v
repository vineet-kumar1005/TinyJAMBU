`timescale 1ns / 1ps

module tinyjambu_datapath (
    input  wire         clk,
    input  wire         rst,

    input  wire         load_key,   
    input  wire         xor_frame,  
    input  wire         shift_en,   
    input  wire         xor_data,   
    
    input  wire         is_last_blk, 
    input  wire [1:0]   valid_bytes, 
    
    input  wire [127:0] key_in,     
    input  wire [2:0]   frame_bits, 
    input  wire [31:0]  data_in,    

    output wire [31:0]  cipher_out, 
    output wire [31:0]  tag_out     
);

    reg [127:0] S;
    reg [127:0] K;
    wire [31:0] state_update;

    tinyjambu_nlfsr32 nlfsr_inst (
        .state_in(S),
        .key_in(K),
        .state_update(state_update)
    );

    always @(posedge clk) begin
        if (rst) begin
            S <= 128'b0;
            K <= 128'b0;
        end 
        else if (load_key) begin
            K <= key_in;
            S <= 128'b0;
        end 
        else if (xor_frame) begin
            S[38:36] <= S[38:36] ^ frame_bits;
        end 
        else if (shift_en) begin
            S <= {state_update, S[127:32]};
            K <= {K[31:0], K[127:32]};
        end 
        else if (xor_data) begin
            S[127:96] <= S[127:96] ^ data_in;
            
            if (is_last_blk && valid_bytes != 2'b00) begin
                S[33:32] <= S[33:32] ^ valid_bytes;
            end
        end
    end

    assign cipher_out = S[95:64] ^ data_in;
    assign tag_out = S[95:64];

endmodule