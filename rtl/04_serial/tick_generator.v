`timescale 1ns / 1ps

module tick_generator #(
    parameter integer CYCLES_PER_TICK = 10
) (
    input  wire clk, reset,
    output reg  tick
);
    localparam integer CNT_WIDTH = $clog2(CYCLES_PER_TICK);
    reg [CNT_WIDTH-1:0] cnt;
    always @(posedge clk) begin
        if (reset) begin
            cnt <= 0;
            tick <= 1'b0;
        end
        else begin
            if (cnt == CYCLES_PER_TICK - 1) begin
                cnt <= 0;
            end
            else begin
                cnt <= cnt + 1'b1;
            end
            tick <= (cnt == CYCLES_PER_TICK - 2);
        end
    end
endmodule
