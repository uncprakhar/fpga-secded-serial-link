`timescale 1ns / 1ps

module comparator_lesseq_4bit(
    input wire [3:0] A,
    input wire [3:0] B,
    output wire lesseq
);
    wire eq3 = ~(A[3] ^ B[3]);
    wire eq2 = ~(A[2] ^ B[2]);
    wire eq1 = ~(A[1] ^ B[1]);
    wire temp = (A[3] & ~B[3]) |(eq3 & A[2] & ~B[2]) |(eq3 & eq2 & A[1] & ~B[1]) |(eq3 & eq2 & eq1 & A[0] & ~B[0]);
    assign lesseq = ~temp;
endmodule
