`timescale 1ns / 1ps

module serial_tx8 (
    input  wire       clk, reset, bit_tick, start,
    input  wire [7:0] data_in,
    output wire       serial_out,
    output reg        busy, done
);
    localparam integer NBITS = 8;
    localparam integer BCNT_W = $clog2(NBITS);
    localparam [2:0] IDLE = 3'd0, WAIT_TICK = 3'd1, START = 3'd2, DATA = 3'd3, STOP = 3'd4;
    reg [BCNT_W-1:0] bitcnt;
    reg [2:0] state;
    reg tx;
    reg [NBITS-1:0] shreg;

    assign serial_out = tx;
    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            shreg <= 0;
            bitcnt <= 0;
            tx <= 1'b1;
            busy <= 1'b0;
            done <= 1'b0;
        end
        else begin
            done <= 1'b0;
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    if (start) begin
                        shreg <= data_in;
                        busy <= 1'b1;
                        state <= WAIT_TICK;
                    end
                end
                WAIT_TICK: begin
                    if (bit_tick) begin
                        tx <= 1'b0;
                        state <= START;
                    end
                end
                START: begin
                    if (bit_tick) begin
                        tx <= shreg[0];
                        shreg <= {1'b0, shreg[NBITS-1:1]};
                        bitcnt <= 0;
                        state <= DATA;
                    end
                end
                DATA: begin
                    if (bit_tick) begin
                        if (bitcnt == NBITS - 1) begin
                            tx <= 1'b1;
                            state <= STOP;
                        end
                        else begin
                            tx <= shreg[0];
                            shreg <= {1'b0, shreg[NBITS-1:1]};
                            bitcnt <= bitcnt + 1'b1;
                        end
                    end
                end
                STOP: begin
                    if (bit_tick) begin
                        busy <= 1'b0;
                        done <= 1'b1;
                        state <= IDLE;
                    end
                end
                default: begin
                    state <= IDLE;
                    tx <= 1'b1;
                    busy <= 1'b0;
                end
            endcase
        end
    end
endmodule
