`timescale 1ns / 1ps

module press_counter (
    input  wire       clk, reset, inc,
    output reg  [7:0] count
);
    always @(posedge clk) begin
        if (reset) begin
            count <= 8'd0;
        end
        else if (inc) begin
            count <= count + 8'd1;
        end
    end
endmodule
