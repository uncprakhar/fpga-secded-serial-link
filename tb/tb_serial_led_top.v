`timescale 1ns / 1ps

module tb_serial_led_top;
    localparam integer STABLE = 4;
    localparam integer BIT    = 4;
    localparam integer ANIM   = 50;

    reg         clk, btnC, btnU;
    reg  [15:0] sw;
    wire [15:0] led;

    serial_led_top #(
        .STABLE_CYCLES(STABLE),
        .BIT_CYCLES(BIT),
        .ANIM_CYCLES(ANIM)
    ) dut (
        .clk(clk), .btnC(btnC), .btnU(btnU), .sw(sw), .led(led)
    );

    wire       reset          = dut.reset;
    wire       press_pulse    = dut.press_pulse;
    wire       animation_tick = dut.animation_tick;
    wire       command_valid  = dut.command_valid;
    wire       word_valid     = dut.word_valid;
    wire       frame_error    = dut.frame_error;
    wire [3:0] command_out    = dut.command_out;
    wire [1:0] mode           = dut.mode;
    wire       serial_line    = led[10];
    wire       tx_busy        = led[11];
    wire       rx_busy        = led[12];
    wire [2:0] status         = led[15:13];
    wire [7:0] pattern        = led[7:0];

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer errors = 0;
    integer frames = 0, cv_count = 0, wv_count = 0, fe_count = 0, pp_count = 0;
    integer f0, c0, e0;
    reg prev_tx = 1'b0;
    reg checking = 1'b0;
    reg done_flag = 1'b0;
    reg [1:0] m_mode;
    reg [7:0] m_pat;
    reg [2:0] m_status;
    reg r_s, cv_s, wv_s, fe_s, at_s, ne_s, sc_s, de_s;
    reg [3:0] c_s;

    task chk;
        input ok;
        input [8*48:1] msg;
        begin
            if (!ok) begin
                $display("FAIL %0s @ %0t ns", msg, $time);
                errors = errors + 1;
            end
        end
    endtask

    always @(posedge clk) begin
        r_s = reset; cv_s = command_valid; c_s = command_out; at_s = animation_tick;
        wv_s = word_valid; fe_s = frame_error;
        ne_s = dut.no_error; sc_s = dut.single_error_corrected; de_s = dut.double_error_detected;
        if (r_s === 1'b1) begin
            m_mode = 2'd0;
            m_pat = 8'h00;
            m_status = 3'b000;
        end
        else begin
            if (cv_s === 1'b1 && c_s[3:2] == 2'b00) begin
                m_mode = c_s[1:0];
                m_pat = (c_s[1:0] == 2'd0) ? 8'h00 : (c_s[1:0] == 2'd1) ? 8'hFF : (c_s[1:0] == 2'd2) ? 8'hAA : 8'h01;
            end
            else if (at_s === 1'b1) begin
                if (m_mode == 2'd2) m_pat = ~m_pat;
                else if (m_mode == 2'd3) m_pat = {m_pat[6:0], m_pat[7]};
            end
            if (fe_s === 1'b1) m_status = 3'b100;
            else if (wv_s === 1'b1) m_status = {de_s, sc_s, ne_s};
        end
    end

    always @(negedge clk) begin
        if (tx_busy === 1'b1 && prev_tx === 1'b0) frames = frames + 1;
        prev_tx = tx_busy;
        if (command_valid === 1'b1) cv_count = cv_count + 1;
        if (word_valid === 1'b1) wv_count = wv_count + 1;
        if (frame_error === 1'b1) fe_count = fe_count + 1;
        if (press_pulse === 1'b1) pp_count = pp_count + 1;
        if (checking) begin
            if (pattern !== m_pat || mode !== m_mode) chk(1'b0, "led_controller does not match the specification");
            if (status !== m_status) chk(1'b0, "status LEDs do not match the last frame");
            if (status === 3'b011 || status === 3'b101 || status === 3'b110 || status === 3'b111) chk(1'b0, "more than one status LED on");
            if (led[9:8] !== 2'b00) chk(1'b0, "LED9 or LED8 not 0");
        end
    end

    task press_btnU;
        begin
            @(negedge clk) btnU = 1'b1;
            @(negedge clk) btnU = 1'b0;
            @(negedge clk) btnU = 1'b1;
            repeat (6) @(negedge clk);
            btnU = 1'b0;
            @(negedge clk) btnU = 1'b1;
            @(negedge clk) btnU = 1'b0;
            repeat (4) @(negedge clk);
        end
    endtask

    task press_btnC;
        input integer hold;
        begin
            @(negedge clk) btnC = 1'b1;
            @(negedge clk) btnC = 1'b0;
            repeat (2) @(negedge clk);
            btnC = 1'b1;
            @(negedge clk) btnC = 1'b0;
            @(negedge clk) btnC = 1'b1;
            repeat (3) @(negedge clk);
            btnC = 1'b0;
            @(negedge clk) btnC = 1'b1;
            repeat (hold) @(negedge clk);
            btnC = 1'b0;
            @(negedge clk) btnC = 1'b1;
            @(negedge clk) btnC = 1'b0;
            repeat (2) @(negedge clk);
            btnC = 1'b1;
            @(negedge clk) btnC = 1'b0;
        end
    endtask

    task wait_idle;
        begin
            repeat (3) @(negedge clk);
            while (tx_busy !== 1'b0 || rx_busy !== 1'b0) @(negedge clk);
            repeat (3) @(negedge clk);
        end
    endtask

    task send;
        input [3:0] cmd;
        input [7:0] mask;
        input integer hold;
        begin
            @(negedge clk);
            sw[3:0] = cmd;
            sw[11:4] = mask;
            f0 = frames;
            c0 = cv_count;
            e0 = wv_count + fe_count;
            press_btnC(hold);
            wait_idle;
            chk(frames - f0 == 1, "button press did not send exactly one frame");
            chk(wv_count + fe_count - e0 == 1, "frame did not complete exactly once");
        end
    endtask

    initial begin
        btnC = 1'b0;
        btnU = 1'b0;
        sw = 16'h0000;
        repeat (3) @(negedge clk);
        press_btnU;
        checking = 1'b1;
        chk(led === 16'h0400, "after reset only LED10 (idle line) should be on");

        sw[15:12] = 4'hF;
        send(4'h1, 8'h00, 400);
        chk(cv_count - c0 == 1 && status === 3'b001 && mode === 2'd1 && pattern === 8'hFF, "step 1: long press, ON");
        send(4'h1, 8'h00, 60);
        chk(cv_count - c0 == 1 && status === 3'b001 && pattern === 8'hFF, "step 1: second press");

        send(4'h2, 8'h00, 60);
        chk(cv_count - c0 == 1 && status === 3'b001 && mode === 2'd2, "step 2: ALTERNATE, no error");
        repeat (2 * ANIM) @(negedge clk);

        send(4'h3, 8'h08, 60);
        chk(cv_count - c0 == 1 && status === 3'b010 && mode === 2'd3, "step 3: CHASE, one corrected error");
        repeat (3 * ANIM) @(negedge clk);

        send(4'h0, 8'h21, 60);
        chk(cv_count - c0 == 0 && status === 3'b100 && mode === 2'd3, "step 4: double error, CHASE keeps running");
        repeat (3 * ANIM) @(negedge clk);

        send(4'hA, 8'h00, 60);
        chk(cv_count - c0 == 1 && status === 3'b001 && mode === 2'd3, "step 5: unsupported command ignored");
        repeat (2 * ANIM) @(negedge clk);

        @(negedge clk);
        sw[3:0] = 4'h1;
        sw[11:4] = 8'h00;
        f0 = frames;
        c0 = cv_count;
        e0 = fe_count;
        press_btnC(30);
        while (tx_busy !== 1'b1) @(negedge clk);
        force dut.link.serial_line = 1'b0;
        while (frame_error !== 1'b1) @(negedge clk);
        release dut.link.serial_line;
        wait_idle;
        chk(fe_count - e0 == 1 && cv_count - c0 == 0 && status === 3'b100 && mode === 2'd3, "framing error: rejected, mode unchanged");

        send(4'h0, 8'h00, 60);
        chk(cv_count - c0 == 1 && status === 3'b001 && mode === 2'd0 && pattern === 8'h00, "step 6: recovery, OFF");

        repeat (2 * ANIM) @(negedge clk);
        chk(pattern === 8'h00, "OFF pattern changed");

        press_btnU;
        chk(led === 16'h0400, "after second reset only LED10 should be on");
        chk(pp_count == frames, "press_pulse count does not match frames");

        done_flag = 1'b1;
        if (errors == 0)
            $display("PASS: demonstration steps 1-6 and the framing-error case passed with 0 errors (%0d frames, %0d command_valid pulses).", frames, cv_count);
        else
            $display("FAIL: %0d error(s).", errors);
        $finish;
    end

    initial begin
        #2_000_000;
        if (!done_flag) begin
            $display("FAIL: Simulation timed out.");
            $finish;
        end
    end
endmodule
