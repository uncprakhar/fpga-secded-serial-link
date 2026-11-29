`timescale 1ns / 1ps

module secded_decoder (
    input wire [7:0] received,
    output wire [3:0] data_out,
    output wire [7:0] corrected_codeword,
    output wire [2:0] syndrome,
    output wire no_error,
    output wire single_error_corrected,
    output wire double_error_detected,
    output wire data_valid
);
    assign syndrome[0] = received[0] ^ received[2] ^ received[4] ^ received[6];
    assign syndrome[1] = received[1] ^ received[2] ^ received[5] ^ received[6];
    assign syndrome[2] = received[3] ^ received[4] ^ received[5] ^ received[6];

    wire P = received[0] ^ received[1] ^ received[2] ^ received[3] ^ received[4] ^ received[5] ^ received[6] ^ received[7];
    assign no_error = (syndrome == 3'b000) && (P == 1'b0);
    assign single_error_corrected = (P == 1'b1);
    assign double_error_detected = (syndrome != 3'b000) && (P == 1'b0);
    assign data_valid = ~double_error_detected;

    wire [7:0] mask;
    assign mask[0] = (P && (syndrome == 3'd1));
    assign mask[1] = (P && (syndrome == 3'd2));
    assign mask[2] = (P && (syndrome == 3'd3));
    assign mask[3] = (P && (syndrome == 3'd4));
    assign mask[4] = (P && (syndrome == 3'd5));
    assign mask[5] = (P && (syndrome == 3'd6));
    assign mask[6] = (P && (syndrome == 3'd7));
    assign mask[7] = (P && (syndrome == 3'd0));

    assign corrected_codeword = received ^ mask;
    assign data_out = {corrected_codeword[2], corrected_codeword[4], corrected_codeword[5], corrected_codeword[6]};
endmodule
