`timescale 1ns / 1ps

module tb_button_conditioner;
    localparam integer N = 4;

    reg  clk       = 1'b0;
    reg  reset     = 1'b1;
    reg  button_in = 1'b0;
    wire debounced_level, press_pulse, release_pulse;
    wire [7:0] count;

    button_conditioner #(.STABLE_CYCLES(N)) dut (
        .clk(clk), .reset(reset), .button_in(button_in),
        .debounced_level(debounced_level),
        .press_pulse(press_pulse), .release_pulse(release_pulse)
    );

    press_counter pc (
        .clk(clk), .reset(reset), .inc(press_pulse), .count(count)
    );

    always #5 clk = ~clk;

    integer errors     = 0;
    integer press_n    = 0;
    integer release_n  = 0;
    integer press_base = 0;
    integer p0 = 0, r0 = 0;
    integer k = 0;
    reg     pp_prev = 1'b0;
    reg     rp_prev = 1'b0;
    reg     rst_s   = 1'b0;
    reg     started = 1'b0;

    task check;
        input ok;
        input [8*50:1] msg;
        begin
            if (!ok) begin
                errors = errors + 1;
                $display("FAIL @ %0t ns: %0s", $time, msg);
            end
        end
    endtask

    always @(posedge clk) begin
        rst_s   = reset;
        started = 1'b1;
    end

    always @(negedge clk) begin
        if (started) begin
            if (press_pulse   === 1'b1) press_n   = press_n   + 1;
            if (release_pulse === 1'b1) release_n = release_n + 1;
            if (press_pulse === 1'b1 && pp_prev === 1'b1)
                check(1'b0, "press_pulse lasted more than one cycle");
            if (release_pulse === 1'b1 && rp_prev === 1'b1)
                check(1'b0, "release_pulse lasted more than one cycle");
            if (press_pulse === 1'b1 && release_pulse === 1'b1)
                check(1'b0, "press and release pulse together");
            if (rst_s === 1'b1) begin
                press_base = press_n;
                check(debounced_level === 1'b0 && press_pulse === 1'b0 &&
                      release_pulse === 1'b0 && count === 8'd0,
                      "outputs not 0 after a reset edge");
            end
            pp_prev = press_pulse;
            rp_prev = release_pulse;
        end
    end

    task set;
        input v;
        begin
            button_in = v;
        end
    endtask

    task hold;
        input integer n;
        begin
            repeat (n) @(negedge clk);
        end
    endtask

    task mark;
        begin
            p0 = press_n;
            r0 = release_n;
        end
    endtask

    task expect_pr;
        input integer dp;
        input integer dr;
        input [8*50:1] msg;
        begin
            check((press_n - p0) == dp && (release_n - r0) == dr, msg);
        end
    endtask

    task count_ok;
        input [8*50:1] msg;
        begin
            check(count === ((press_n - press_base) % 256), msg);
        end
    endtask

    task accepted_at_n_plus_2;
        input [8*50:1] msg;
        integer j;
        begin
            for (j = 1; j <= N + 1; j = j + 1) begin
                @(posedge clk); #1;
                check(debounced_level === 1'b0 && press_pulse === 1'b0 && release_pulse === 1'b0, msg);
            end
            @(posedge clk); #1;
            check(debounced_level === 1'b1 && press_pulse === 1'b1 && release_pulse === 1'b0, msg);
            @(posedge clk); #1;
            check(debounced_level === 1'b1 && press_pulse === 1'b0 && release_pulse === 1'b0, msg);
        end
    endtask

    initial begin
        @(negedge clk);

        repeat (3) begin
            @(posedge clk); #1;
            check(debounced_level === 1'b0 && press_pulse === 1'b0 &&
                  release_pulse === 1'b0 && count === 8'd0, "T1 reset values");
        end
        @(negedge clk);
        reset = 1'b0;
        hold(2);
        mark;
        set(1'b1);
        accepted_at_n_plus_2("T1 clean press accepted at edge N+2");
        check(count === 8'd1, "T1 count after first press");
        @(negedge clk);
        hold(6 * N);
        set(1'b0);
        hold(6 * N);
        expect_pr(1, 1, "T1/T2 one press pulse and one release pulse");
        count_ok("T2 count");

        mark;
        set(1'b1); hold(8 * N);
        set(1'b0); hold(8 * N);
        expect_pr(1, 1, "T2 clean press and release");

        mark;
        set(1'b1); hold(N - 1);
        set(1'b0); hold(8 * N);
        expect_pr(0, 0, "T3 glitch of N-1 periods must be rejected");
        check(debounced_level === 1'b0, "T3 level after rejected glitch");

        mark;
        set(1'b1); hold(N);
        set(1'b0); hold(8 * N);
        expect_pr(1, 1, "T3 pulse of N periods must be accepted");

        mark;
        set(1'b1); hold(1);
        set(1'b0); hold(1);
        set(1'b1); hold(3);
        set(1'b0); hold(2);
        set(1'b1); hold(8 * N);
        expect_pr(1, 0, "T4 bouncing press gives one press pulse");
        check(debounced_level === 1'b1, "T4 level after bounce");

        set(1'b0); hold(8 * N);
        mark;
        set(1'b1); hold(110);
        expect_pr(1, 0, "T5 long hold gives exactly one press pulse");
        check(debounced_level === 1'b1, "T5 level while held");

        mark;
        set(1'b0); hold(2);
        set(1'b1); hold(1);
        set(1'b0); hold(3);
        set(1'b1); hold(1);
        set(1'b0); hold(8 * N);
        expect_pr(0, 1, "T6 bouncing release gives one release pulse");
        check(debounced_level === 1'b0, "T6 level after release");

        for (k = 0; k < 3; k = k + 1) begin
            mark;
            set(1'b1); hold(6 * N);
            set(1'b0); hold(6 * N);
            expect_pr(1, 1, "T7 accepted press");
        end
        count_ok("T7 count equals presses since reset");

        set(1'b1); hold(3);
        mark;
        reset = 1'b1; set(1'b0); hold(2);
        reset = 1'b0; hold(8 * N);
        expect_pr(0, 0, "T8a reset during partial qualification");
        check(debounced_level === 1'b0 && count === 8'd0, "T8a state after reset");

        set(1'b1); hold(3);
        mark;
        reset = 1'b1; hold(1);
        reset = 1'b0;
        accepted_at_n_plus_2("T8a qualification restarts from zero");
        @(negedge clk);
        hold(4);
        expect_pr(1, 0, "T8a one press, no release after restart");
        count_ok("T8a count");

        set(1'b0); hold(8 * N);
        set(1'b1); hold(8 * N);
        mark;
        reset = 1'b1; hold(2);
        reset = 1'b0;
        accepted_at_n_plus_2("T8b reset while HIGH, accepted at edge N+2");
        @(negedge clk);
        hold(4);
        expect_pr(1, 0, "T8b one press pulse and no release pulse");
        count_ok("T8b count");

        $display("----------------------------------------");
        $display("TEST SUMMARY");
        $display("press pulses  : %0d", press_n);
        $display("release pulses: %0d", release_n);
        $display("errors        : %0d", errors);
        if (errors == 0)
            $display("RESULT: PASS - all 8 verification requirements met (N = %0d)", N);
        else
            $display("RESULT: FAIL - %0d error(s)", errors);
        $display("----------------------------------------");
        $finish;
    end

    initial begin
        #50000;
        $display("RESULT: FAIL - timeout, simulation did not finish");
        $finish;
    end
endmodule
