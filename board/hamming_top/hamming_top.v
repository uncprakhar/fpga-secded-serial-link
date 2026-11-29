`timescale 1ns / 1ps

module hamming_top(
    input [12:0] sw,
    input clk,
    output [15:0] led,
    output [3:0] anodes,
    output [6:0] cathodes
    );
    reg [7:0] A = 8'b00000000, B = 8'b00000000;
    wire [7:0] A2, B2;
    assign led[13:8] = 6'b000000;
    multiplexer outputA(
        .a(sw[7:0]),
        .b(A),
        .sw8(sw[8]),
        .c(A2)
    );
    multiplexer outputB(
        .a(B),
        .b(sw[7:0]),
        .sw8(sw[8]),
        .c(B2)
    );
    always @(posedge clk) begin
        A <= A2;
        B <= B2;
    end
    wire [3:0] distance;
    hamming_distance8 answer(
        .A(A),
        .B(B),
        .threshold(sw[12:9]),
        .difference(led[7:0]),
        .distance(distance),
        .equal(led[15]),
        .within_threshold(led[14])
    );
    distance_display sevensegment(
        .clk(clk),
        .distance(distance),
        .anod(anodes),
        .cathodes(cathodes)
    );

endmodule
