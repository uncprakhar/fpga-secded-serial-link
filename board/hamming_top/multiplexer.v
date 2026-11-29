`timescale 1ns / 1ps

module multiplexer(
    input [7:0] a,
    input [7:0] b,
    input sw8,
    output [7:0] c
    );
    assign c[7] = (~sw8 & a[7]) | (sw8 & b[7]);
    assign c[6] = (~sw8 & a[6]) | (sw8 & b[6]);
    assign c[5] = (~sw8 & a[5]) | (sw8 & b[5]);
    assign c[4] = (~sw8 & a[4]) | (sw8 & b[4]);
    assign c[3] = (~sw8 & a[3]) | (sw8 & b[3]);
    assign c[2] = (~sw8 & a[2]) | (sw8 & b[2]);
    assign c[1] = (~sw8 & a[1]) | (sw8 & b[1]);
    assign c[0] = (~sw8 & a[0]) | (sw8 & b[0]);
endmodule
