`timescale 1ns / 1ps

module tb_hamming_distance8;
    reg [7:0] A;
    reg [7:0] B;
    reg [3:0] threshold;
    wire [7:0] difference;
    wire [3:0] distance;
    wire equal;
    wire within_threshold;
    hamming_distance8 uut(
        .A(A),
        .B(B),
        .threshold(threshold),
        .difference(difference),
        .distance(distance),
        .equal(equal),
        .within_threshold(within_threshold)
    );
    reg [7:0] correctdiff;
    reg [3:0] correctdist;
    reg correcteq;
    reg correctwithin;
    integer total = 0;
    integer errors = 0;
    integer i, j, k;
    initial begin
        for(k = 0;k <= 15;k = k+5) begin
            threshold = k;
            for(i = 0;i < 256;i = i+1) begin
                A = i;
                for(j = 0;j < 256;j = j+1) begin
                    B = j;
                    #1;
                    correctdiff = A ^ B;
                    correctdist = correctdiff[0] + correctdiff[1] + correctdiff[2] + correctdiff[3] + correctdiff[4] + correctdiff[5] + correctdiff[6] + correctdiff[7];
                    correcteq = (A == B) ? 1'b1 : 1'b0;
                    correctwithin = (correctdist <= threshold) ? 1'b1 : 1'b0;
                    if (difference !== correctdiff || distance !== correctdist || equal !== correcteq || within_threshold !== correctwithin) begin
                        $display("Mismatch: ", A, " and ", B);
                        errors = errors+1;
                    end
                    total = total+1;
                end
            end
        end
        $display("-------------------------------------------------");
        if (errors == 0) begin
            $display("SUCCESS");
        end else begin
            $display("FAIL");
        end
        $display("-------------------------------------------------");
        $finish;
    end
endmodule
