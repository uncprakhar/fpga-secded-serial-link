`timescale 1ns / 1ps

module led_controller (
    input  wire       clk, reset, animation_tick,
    input  wire [3:0] command,
    input  wire       command_valid,
    output reg  [1:0] mode,
    output reg  [7:0] led_pattern
);
    localparam [1:0] OFF = 2'd0, ON = 2'd1, ALTERNATE = 2'd2, CHASE = 2'd3;
    always @(posedge clk) begin
        if (reset) begin
            mode <= OFF;
            led_pattern <= 8'h00;
        end
        else if (command_valid && command[3:2] == 2'b00) begin
            mode <= command[1:0];
            case (command[1:0])
                OFF:       led_pattern <= 8'h00;
                ON:        led_pattern <= 8'hFF;
                ALTERNATE: led_pattern <= 8'hAA;
                CHASE:     led_pattern <= 8'b00000001;
            endcase
        end
        else if (animation_tick) begin
            if (mode == ALTERNATE)
                led_pattern <= ~led_pattern;
            else if (mode == CHASE)
                led_pattern <= {led_pattern[6:0], led_pattern[7]};
        end
    end
endmodule
