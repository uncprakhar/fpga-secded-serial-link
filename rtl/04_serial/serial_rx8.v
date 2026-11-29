`timescale 1ns / 1ps

module serial_rx8 (
    input  wire       clk, reset, bit_tick, serial_in,
    output reg  [7:0] data_out,
    output reg        word_valid, frame_error, busy
);
    localparam integer NBITS = 8;
    localparam integer BCNT_W = $clog2(NBITS);

    localparam [1:0] WAIT_START   = 2'd0,
                     RECEIVE_DATA = 2'd1,
                     CHECK_STOP   = 2'd2;

    reg [1:0] state;
    reg [NBITS-1:0] shreg;
    reg [BCNT_W-1:0] bitcnt;

    always @(posedge clk) begin
        if (reset) begin
            state <= WAIT_START;
            shreg <= 0;
            bitcnt <= 0;
            data_out <= 8'h00;
            word_valid <= 1'b0;
            frame_error <= 1'b0;
            busy <= 1'b0;
        end
        else begin
            word_valid <= 1'b0;
            frame_error <= 1'b0;
            case (state)
                WAIT_START: begin
                    if (bit_tick && !serial_in) begin
                        busy <= 1'b1;
                        bitcnt <= 0;
                        state <= RECEIVE_DATA;
                    end
                end
                RECEIVE_DATA: begin
                    if (bit_tick) begin
                        shreg <= {serial_in, shreg[NBITS-1:1]};
                        if (bitcnt == NBITS - 1)
                            state <= CHECK_STOP;
                        else
                            bitcnt <= bitcnt + 1'b1;
                    end
                end
                CHECK_STOP: begin
                    if (bit_tick) begin
                        busy <= 1'b0;
                        if (serial_in) begin
                            data_out <= shreg;
                            word_valid <= 1'b1;
                        end
                        else
                            frame_error <= 1'b1;
                        state <= WAIT_START;
                    end
                end
                default: begin
                    state <= WAIT_START;
                    busy <= 1'b0;
                end
            endcase
        end
    end
endmodule
