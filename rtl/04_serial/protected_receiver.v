`timescale 1ns / 1ps

module protected_receiver (
    input  wire       clk, reset, bit_tick, serial_in,
    output wire [7:0] received_word, corrected_word,
    output wire [3:0] command,
    output wire       command_valid, word_valid, busy,
    output wire       no_error, single_error_corrected,
    output wire       double_error_detected, frame_error
);
    wire [2:0] tempsyndrome;
    wire datavalid;
    serial_rx8 receive (
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .serial_in(serial_in),
        .data_out(received_word),
        .word_valid(word_valid),
        .frame_error(frame_error),
        .busy(busy)
    );
    secded_decoder decode (
        .received(received_word),
        .data_out(command),
        .corrected_codeword(corrected_word),
        .syndrome(tempsyndrome),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .data_valid(datavalid)
    );
    assign command_valid = word_valid & datavalid;
endmodule
