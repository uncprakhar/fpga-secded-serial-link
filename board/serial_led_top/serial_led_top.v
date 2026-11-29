`timescale 1ns / 1ps

module serial_led_top #(
    parameter integer STABLE_CYCLES = 1_000_000,
    parameter integer BIT_CYCLES    = 10_000_000,
    parameter integer ANIM_CYCLES   = 25_000_000
) (
    input  wire        clk, btnC, btnU,
    input  wire [15:0] sw,
    output wire [15:0] led
);
    wire reset;
    wire press_pulse, tempbtnlevel, temprelease;
    wire serial_line, tx_busy, tx_done, rx_busy;
    wire [7:0] tempencoded, tempchannel, tempreceived, tempcorrected;
    wire [3:0] tempweight, command_out;
    wire command_valid, word_valid, frame_error;
    wire no_error, single_error_corrected, double_error_detected;
    wire animation_tick;
    wire [1:0] mode;
    wire [7:0] led_pattern;
    wire last_no_error, last_corrected, last_rejected;

    synchronizer rstsync (
        .clk(clk),
        .reset(1'b0),
        .async_in(btnU),
        .sync_out(reset)
    );
    button_conditioner #(.STABLE_CYCLES(STABLE_CYCLES)) sendbutton (
        .clk(clk),
        .reset(reset),
        .button_in(btnC),
        .debounced_level(tempbtnlevel),
        .press_pulse(press_pulse),
        .release_pulse(temprelease)
    );
    serial_loopback #(.CYCLES_PER_TICK(BIT_CYCLES)) link (
        .clk(clk),
        .reset(reset),
        .start(press_pulse),
        .command_in(sw[3:0]),
        .error_mask(sw[11:4]),
        .serial_line(serial_line),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .rx_busy(rx_busy),
        .encoded_word(tempencoded),
        .channel_word(tempchannel),
        .received_word(tempreceived),
        .corrected_word(tempcorrected),
        .error_weight(tempweight),
        .command_out(command_out),
        .command_valid(command_valid),
        .word_valid(word_valid),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .frame_error(frame_error)
    );
    tick_generator #(.CYCLES_PER_TICK(ANIM_CYCLES)) animtick (
        .clk(clk),
        .reset(reset),
        .tick(animation_tick)
    );
    led_controller ledctrl (
        .clk(clk),
        .reset(reset),
        .animation_tick(animation_tick),
        .command(command_out),
        .command_valid(command_valid),
        .mode(mode),
        .led_pattern(led_pattern)
    );
    status_register status (
        .clk(clk),
        .reset(reset),
        .word_valid(word_valid),
        .frame_error(frame_error),
        .no_error(no_error),
        .single_error_corrected(single_error_corrected),
        .double_error_detected(double_error_detected),
        .last_no_error(last_no_error),
        .last_corrected(last_corrected),
        .last_rejected(last_rejected)
    );

    assign led[7:0] = led_pattern;
    assign led[9:8] = 2'b00;
    assign led[10] = serial_line;
    assign led[11] = tx_busy;
    assign led[12] = rx_busy;
    assign led[13] = last_no_error;
    assign led[14] = last_corrected;
    assign led[15] = last_rejected;
endmodule
