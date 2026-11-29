`timescale 1ns / 1ps

module equality_8bit(
    input wire [7:0] diff,
    output wire eq
);
    assign eq = ~(diff[0] | diff[1] | diff[2] | diff[3] | diff[4] | diff[5] | diff[6] | diff[7]);
endmodule
