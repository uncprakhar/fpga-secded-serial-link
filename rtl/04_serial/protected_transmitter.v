`timescale 1ns / 1ps

module protected_transmitter (
    input  wire       clk, reset, bit_tick, start,
    input  wire [3:0] command,
    input  wire [7:0] error_mask,
    output wire       serial_out, busy, done,
    output wire [7:0] encoded_word, channel_word,
    output wire [3:0] error_weight
);
    secded_encoder enc(
        .data_in(command),
        .codeword(encoded_word)
    );
    assign channel_word = encoded_word ^ error_mask;
    wire [7:0] tempdiff;
    wire tempeq, tempwt;
    hamming_distance8 distcalc(
        .A(encoded_word),
        .B(channel_word),
        .threshold(4'b0001),
        .difference(tempdiff),
        .distance(error_weight),
        .equal(tempeq),
        .within_threshold(tempwt)
    );
    serial_tx8 transmit(
        .clk(clk),
        .reset(reset),
        .bit_tick(bit_tick),
        .start(start),
        .data_in(channel_word),
        .serial_out(serial_out),
        .busy(busy),
        .done(done)
    );
endmodule
