`timescale 1ns / 1ps

module status_register (
    input  wire clk, reset,
    input  wire word_valid, frame_error,
    input  wire no_error, single_error_corrected, double_error_detected,
    output reg  last_no_error, last_corrected, last_rejected
);
    always @(posedge clk) begin
        if (reset) begin
            last_no_error <= 1'b0;
            last_corrected <= 1'b0;
            last_rejected <= 1'b0;
        end
        else if (frame_error) begin
            last_no_error <= 1'b0;
            last_corrected <= 1'b0;
            last_rejected <= 1'b1;
        end
        else if (word_valid) begin
            last_no_error <= no_error;
            last_corrected <= single_error_corrected;
            last_rejected <= double_error_detected;
        end
    end
endmodule
