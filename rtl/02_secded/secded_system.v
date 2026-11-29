`timescale 1ns / 1ps

module secded_system (
    input wire [3:0] data_in,
    input wire [7:0] error_mask,
    output wire [7:0] codeword,
    output wire [7:0] received,
    output wire [7:0] corrected_codeword,
    output wire [3:0] data_out,
    output wire [2:0] syndrome,
    output wire [3:0] error_weight,
    output wire no_error,
    output wire single_error_corrected,
    output wire double_error_detected,
    output wire data_valid
);
    secded_encoder encode (
        .data_in(data_in),
        .codeword(codeword)
    );
    assign received = codeword ^ error_mask;
    wire [7:0] hddiff;
    wire hdeq, hdwt;
    hamming_distance8 distcalc(
        .A(codeword),
        .B(received),
        .threshold(4'b0001),
        .difference(hddiff),
        .distance(error_weight),
        .equal(hdeq),
        .within_threshold(hdwt)
    );
    secded_decoder decode (
        .received(received),
        .data_out(data_out),
        .corrected_codeword(corrected_codeword),
        .syndrome(syndrome),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .data_valid(data_valid)
    );
endmodule
