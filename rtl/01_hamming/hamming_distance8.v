`timescale 1ns / 1ps

module hamming_distance8(
    input wire [7:0] A,
    input wire [7:0] B,
    input wire [3:0] threshold,
    output wire [7:0] difference,
    output wire [3:0] distance,
    output wire equal,
    output wire within_threshold
);
    assign difference = A ^ B;
    wire sum1_0, c1_0, sum1_1, c1_1, sum1_2, c1_2, sum1_3, c1_3;
    half_adder ha1_0 (difference[0], difference[1], sum1_0, c1_0);
    half_adder ha1_1 (difference[2], difference[3], sum1_1, c1_1);
    half_adder ha1_2 (difference[4], difference[5], sum1_2, c1_2);
    half_adder ha1_3 (difference[6], difference[7], sum1_3, c1_3);
    wire sum2_0, carry2_0, sum2_1, c2_0;
    half_adder ha2_0 (sum1_0, sum1_1, sum2_0, carry2_0);
    full_adder fa2_0 (c1_0, c1_1, carry2_0, sum2_1, c2_0);
    wire sum2_2, carry2_1, sum2_3, c2_1;
    half_adder ha2_1 (sum1_2, sum1_3, sum2_2, carry2_1);
    full_adder fa2_1 (c1_2, c1_3, carry2_1, sum2_3, c2_1);
    wire carry3_0, carry3_1;
    half_adder ha3_0 (sum2_0, sum2_2, distance[0], carry3_0);
    full_adder fa3_0 (sum2_1, sum2_3, carry3_0, distance[1], carry3_1);
    full_adder fa3_1 (c2_0, c2_1, carry3_1, distance[2], distance[3]);
    equality_8bit equalcheck(
        .diff(difference),
        .eq(equal)
    );
    comparator_lesseq_4bit thresholdcheck(
        .A(distance),
        .B(threshold),
        .lesseq(within_threshold)
    );
endmodule
