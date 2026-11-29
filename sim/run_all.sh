#!/usr/bin/env bash
# runs all the testbenches with icarus verilog
# (mac: brew install icarus-verilog, linux: apt install iverilog)
set -e
cd "$(dirname "$0")/.."
mkdir -p sim/build
RTL=$(find rtl -name '*.v' | sort)

run() {
    local tb=$1; shift
    echo "== $tb"
    iverilog -g2012 -o "sim/build/$tb.vvp" $RTL "$@" "tb/$tb.v"
    vvp -n "sim/build/$tb.vvp" | grep -E "PASS|FAIL|SUCCESS|Passed|Failed|passed|errors"
}

run tb_hamming_distance8
run tb_secded_system
run tb_button_conditioner
run tb_protected_transmitter
run tb_serial_loopback
run tb_serial_led_top board/serial_led_top/serial_led_top.v

echo "== hamming_top and secded_top (compile only)"
iverilog -g2012 -o sim/build/hamming_top.vvp $RTL board/hamming_top/*.v
iverilog -g2012 -o sim/build/secded_top.vvp $RTL board/secded_top/*.v
echo "ok"
