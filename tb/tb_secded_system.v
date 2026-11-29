`timescale 1ns / 1ps

module secded_ref (
    input  wire [3:0] d,
    input  wire [7:0] mask,
    output reg  [7:0] cw,
    output reg  [7:0] rx,
    output reg  [3:0] wt
);
    integer b, s;
    always @* begin
        cw = 8'b00000000;
        cw[2] = d[3];
        cw[4] = d[2];
        cw[5] = d[1];
        cw[6] = d[0];

        s = cw[2] + cw[4] + cw[6];
        cw[0] = s % 2;
        s = cw[2] + cw[5] + cw[6];
        cw[1] = s % 2;
        s = cw[4] + cw[5] + cw[6];
        cw[3] = s % 2;
        s = 0;
        for (b = 0; b < 7; b = b + 1) s = s + cw[b];
        cw[7] = s % 2;

        rx = cw ^ mask;

        s = 0;
        for (b = 0; b < 8; b = b + 1) s = s + mask[b];
        wt = s;
    end
endmodule

module tb_secded_system;
    reg [3:0] data_in;
    reg [7:0] error_mask;
    wire [7:0] codeword;
    wire [7:0] received;
    wire [7:0] corrected_codeword;
    wire [3:0] data_out;
    wire [2:0] syndrome;
    wire [3:0] error_weight;
    wire no_error;
    wire single_error_corrected;
    wire double_error_detected;
    wire data_valid;

    secded_system uut (
        .data_in(data_in),
        .codeword(codeword),
        .error_mask(error_mask),
        .received(received),
        .corrected_codeword(corrected_codeword),
        .data_out(data_out),
        .syndrome(syndrome),
        .error_weight(error_weight),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .data_valid(data_valid)
    );

    wire [7:0] ref_cw;
    wire [7:0] ref_rx;
    wire [3:0] ref_wt;

    secded_ref ref_model (
        .d(data_in),
        .mask(error_mask),
        .cw(ref_cw),
        .rx(ref_rx),
        .wt(ref_wt)
    );

    wire cw_ok      = (codeword === ref_cw);
    wire rx_ok      = (received === ref_rx);
    wire weight_ok  = (error_weight === ref_wt);
    wire diff_ok    = (uut.hddiff === error_mask);
    wire onehot_ok  = ((no_error + single_error_corrected + double_error_detected) === 1);
    wire defined_ok = ((^{codeword, received, corrected_codeword, data_out, syndrome,
                          error_weight, no_error, single_error_corrected,
                          double_error_detected, data_valid}) !== 1'bx);
    wire common_ok  = cw_ok && rx_ok && weight_ok && diff_ok && onehot_ok && defined_ok;

    integer i, j, k;
    integer pass_count = 0;
    integer fail_count = 0;

    initial begin
        for (i = 0; i < 16; i = i + 1) begin
            data_in = i;

            error_mask = 8'b00000000;
            #1;
            if (common_ok && no_error && data_valid && data_out == data_in && !single_error_corrected && !double_error_detected && error_weight == 0)
                pass_count = pass_count + 1;
            else begin
                $display("FAIL [No Error]: data_in=%b", data_in);
                fail_count = fail_count + 1;
            end
            for (j = 0; j < 8; j = j + 1) begin
                error_mask = (1 << j);
                #1;
                if (common_ok && single_error_corrected && data_valid && corrected_codeword == codeword && data_out == data_in && !no_error && !double_error_detected && error_weight == 1)
                    pass_count = pass_count + 1;
                else begin
                    $display("FAIL [Single Error]: data_in=%b, mask=%b", data_in, error_mask);
                    fail_count = fail_count + 1;
                end
            end
            for (j = 0; j < 7; j = j + 1) begin
                for (k = j + 1; k < 8; k = k + 1) begin
                    error_mask = (1 << j) | (1 << k);
                    #1;
                    if (common_ok && double_error_detected && !data_valid && !no_error && !single_error_corrected && error_weight == 2)
                        pass_count = pass_count + 1;
                    else begin
                        $display("FAIL [Double Error]: data_in=%b, mask=%b", data_in, error_mask);
                        fail_count = fail_count + 1;
                    end
                end
            end
        end

        $display("----------------------------------------");
        $display("TEST SUMMARY");
        $display("Total : %0d", pass_count + fail_count);
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);
        $display("----------------------------------------");
        $finish;
    end
endmodule
