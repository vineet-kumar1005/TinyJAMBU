`timescale 1ns / 1ps

module tinyjambu_nlfsr32 (
    input  wire [127:0] state_in,
    input  wire [127:0] key_in,  
    output wire [31:0]  state_update 
);

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : gen_feedback
            assign state_update[i] = state_in[i] ^ state_in[i + 47] ^ 
                                    ~(state_in[i + 70] & state_in[i + 85]) ^ state_in[i + 91] ^ key_in[i];
        end
    endgenerate

endmodule