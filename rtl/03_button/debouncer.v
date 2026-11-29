`timescale 1ns / 1ps

module debouncer #(
    parameter integer STABLE_CYCLES = 1_000_000
)(
    input  wire clk, reset, sync_in,
    output reg  debounced_level
);
    localparam integer CNT_WIDTH = $clog2(STABLE_CYCLES);
    reg [CNT_WIDTH-1:0] cnt;
    always @(posedge clk) begin
        if (reset) begin
            cnt <= 0;
            debounced_level <= 1'b0;
        end
        else if (cnt == STABLE_CYCLES - 1) begin
            cnt <= 0;
            debounced_level <= sync_in;
        end
        else if (sync_in == debounced_level) begin
            cnt <= 0;
        end
        else begin
            cnt <= cnt + 1;
        end
    end
endmodule
