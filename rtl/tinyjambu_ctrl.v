`timescale 1ns / 1ps

module tinyjambu_ctrl (
    input  wire       clk,
    input  wire       rst,

    input  wire       start,       
    input  wire       data_valid,  
    input  wire       has_ad,      
    input  wire       has_pt,  
    input  wire       is_last_blk, 
    
    output wire       ready,       
    output wire       out_valid,   

    // Changed to combinational outputs (driven by always @*)
    output reg        load_key,
    output reg        xor_frame,
    output reg        shift_en,
    output reg        xor_data,
    output reg [2:0]  frame_bits
);

    localparam CYCLES_1024 = 6'd32;
    localparam CYCLES_640  = 6'd20;

    localparam FRAME_NONCE = 3'b001;
    localparam FRAME_AD    = 3'b011;
    localparam FRAME_PT    = 3'b101;
    localparam FRAME_TAG   = 3'b111;

    localparam ST_IDLE         = 4'd0;
    localparam ST_KEY_LOAD     = 4'd1;
    localparam ST_KEY_PERM     = 4'd2;
    localparam ST_NONCE_FRAME  = 4'd3;
    localparam ST_NONCE_PERM   = 4'd4;
    localparam ST_NONCE_DATA   = 4'd5;
    localparam ST_AD_FRAME     = 4'd6;
    localparam ST_AD_PERM      = 4'd7;
    localparam ST_AD_DATA      = 4'd8;
    localparam ST_PT_FRAME     = 4'd9;
    localparam ST_PT_PERM      = 4'd10;
    localparam ST_PT_DATA      = 4'd11;
    localparam ST_TAG_FRAME    = 4'd12;
    localparam ST_TAG_PERM     = 4'd13;
    localparam ST_TAG_DATA     = 4'd14;
    localparam ST_DONE         = 4'd15;

    reg [3:0] state;
    reg [5:0] round_cnt;
    reg [1:0] block_cnt;

    assign ready = (state == ST_NONCE_DATA) || (state == ST_AD_DATA) || (state == ST_PT_DATA);
    assign out_valid = ((state == ST_PT_DATA) && data_valid) || (state == ST_TAG_DATA);

    // =========================================================================
    // COMBINATIONAL CONTROL LOGIC
    // =========================================================================
    always @(*) begin
        load_key   = 0;
        xor_frame  = 0;
        shift_en   = 0;
        xor_data   = 0;
        frame_bits = 3'b000;

        case (state)
            ST_IDLE: begin
                if (start) load_key = 1;
            end
            ST_KEY_PERM, ST_NONCE_PERM, ST_AD_PERM, ST_PT_PERM, ST_TAG_PERM: begin
                shift_en = 1;
            end
            ST_NONCE_FRAME: begin
                xor_frame = 1;
                frame_bits = FRAME_NONCE;
            end
            ST_AD_FRAME: begin
                xor_frame = 1;
                frame_bits = FRAME_AD;
            end
            ST_PT_FRAME: begin
                xor_frame = 1;
                frame_bits = FRAME_PT;
            end
            ST_TAG_FRAME: begin
                xor_frame = 1;
                frame_bits = FRAME_TAG;
            end
            ST_NONCE_DATA, ST_AD_DATA, ST_PT_DATA: begin
                if (data_valid) xor_data = 1;
            end
            default: ;
        endcase
    end

    // =========================================================================
    // SEQUENTIAL STATE MACHINE
    // =========================================================================
    always @(posedge clk) begin
        if (rst) begin
            state       <= ST_IDLE;
            round_cnt   <= 0;
            block_cnt   <= 0;
        end else begin
            case (state)
                ST_IDLE: begin
                    if (start) begin
                        state <= ST_KEY_PERM;
                    end
                end

                ST_KEY_PERM: begin
                    if (round_cnt == CYCLES_1024 - 1) begin
                        round_cnt <= 0;
                        block_cnt <= 0;
                        state     <= ST_NONCE_FRAME;
                    end else begin
                        round_cnt <= round_cnt + 1;
                    end
                end

                ST_NONCE_FRAME: begin
                    state <= ST_NONCE_PERM;
                end
                
                ST_NONCE_PERM: begin
                    if (round_cnt == CYCLES_640 - 1) begin
                        round_cnt <= 0;
                        state     <= ST_NONCE_DATA;
                    end else begin
                        round_cnt <= round_cnt + 1;
                    end
                end
                
                ST_NONCE_DATA: begin
                    if (data_valid) begin
                        if (block_cnt == 2) begin
                            block_cnt <= 0;
                            state <= has_ad ? ST_AD_FRAME : 
                                     has_pt ? ST_PT_FRAME : ST_TAG_FRAME;
                        end else begin
                            block_cnt <= block_cnt + 1;
                            state     <= ST_NONCE_FRAME; 
                        end
                    end
                end

                ST_AD_FRAME: begin
                    state <= ST_AD_PERM;
                end
                
                ST_AD_PERM: begin
                    if (round_cnt == CYCLES_640 - 1) begin
                        round_cnt <= 0;
                        state     <= ST_AD_DATA;
                    end else begin
                        round_cnt <= round_cnt + 1;
                    end
                end
                
                ST_AD_DATA: begin
                    if (data_valid) begin
                        if (is_last_blk) begin
                            block_cnt <= 0;
                            state <= has_pt ? ST_PT_FRAME : ST_TAG_FRAME;
                        end else begin
                            state <= ST_AD_FRAME;
                        end
                    end
                end

                ST_PT_FRAME: begin
                    state <= ST_PT_PERM;
                end
                
                ST_PT_PERM: begin
                    if (round_cnt == CYCLES_1024 - 1) begin
                        round_cnt <= 0;
                        state     <= ST_PT_DATA;
                    end else begin
                        round_cnt <= round_cnt + 1;
                    end
                end
                
                ST_PT_DATA: begin
                    if (data_valid) begin
                        if (is_last_blk) begin
                            block_cnt <= 0;
                            state     <= ST_TAG_FRAME;
                        end else begin
                            state     <= ST_PT_FRAME;
                        end
                    end
                end

                ST_TAG_FRAME: begin
                    state <= ST_TAG_PERM;
                end
                
                ST_TAG_PERM: begin
                    if ((block_cnt == 0 && round_cnt == CYCLES_1024 - 1) || 
                        (block_cnt == 1 && round_cnt == CYCLES_640 - 1)) begin
                        round_cnt <= 0;
                        state     <= ST_TAG_DATA;
                    end else begin
                        round_cnt <= round_cnt + 1;
                    end
                end
                
                ST_TAG_DATA: begin
                    if (block_cnt == 1) begin
                        state <= ST_DONE;
                    end else begin
                        block_cnt <= block_cnt + 1;
                        state     <= ST_TAG_FRAME;
                    end
                end

                ST_DONE: begin
                    state <= ST_IDLE;
                end
            endcase
        end
    end
endmodule