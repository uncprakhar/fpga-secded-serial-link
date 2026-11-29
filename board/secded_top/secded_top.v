`timescale 1ns / 1ps

module secded_top(
    input clk,
    input [11:0] sw,
    output [11:0] led,
    output reg [3:0] anode,
    output wire [6:0] cathode
);
    wire [7:0] corrected_codeword;
    wire [2:0] syndrome;
    wire [3:0] decoded_output;
    wire [3:0] error_weight;
    wire no_error, single_error_corrected, double_error_detected, data_valid;
    secded_system uut (
        .data_in(sw[3:0]),
        .error_mask(sw[11:4]),
        .corrected_codeword(corrected_codeword),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .data_valid(data_valid),
        .data_out(decoded_output),
        .syndrome(syndrome),
        .error_weight(error_weight)
    );
    assign led[7:0] = corrected_codeword;
    assign led[8] = no_error;
    assign led[9] = single_error_corrected;
    assign led[10] = double_error_detected;
    assign led[11] = data_valid;
    reg [16:0] cnt = 17'd0;
    reg [1:0] display = 2'b00;
    always @(posedge clk) begin
        cnt <= cnt + 1;
        if (cnt == 17'd99999) begin
            cnt <= 0;
            display <= (display == 2'b11) ? 2'b00 : display + 1;
        end
    end
    reg [3:0] hexdigit;
    reg dash;
    always @(*) begin
        dash = 1'b0;
        case (display)
            2'b00: begin
                anode = 4'b1110;
                hexdigit = error_weight;
            end
            2'b01: begin
                anode = 4'b1101;
                hexdigit = {1'b0, syndrome};
            end
            2'b10: begin
                anode = 4'b1011;
                hexdigit = decoded_output;
                dash = ~data_valid;
            end
            2'b11: begin
                anode = 4'b0111;
                hexdigit = sw[3:0];
            end
        endcase
    end
    sevenseg_hex numberdisplay(
        .hexdigit(hexdigit),
        .dash(dash),
        .cathode(cathode)
    );

endmodule
