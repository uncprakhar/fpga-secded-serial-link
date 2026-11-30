# fpga-secded-serial-link

Verilog for a small error-correcting serial link on a Basys3 board (Artix-7).

The user sets a 4-bit command on the switches and presses the centre button. The
command gets encoded with an extended Hamming (8,4) code, we XOR an error
pattern into it (also set on the switches), and it is sent one bit at a time
over a single wire to a receiver on the same board. The receiver corrects one
flipped bit, rejects two, and if the command is accepted the LEDs change mode.

Aarav Agarwal and Prakhar Singh did this over several labs of COL215 (Digital Logic and
System Design) at IIT Delhi in 2026. Each lab reused the modules from the
earlier ones without changing them, which is why the code is split by stage.

![datapath](docs/datapath.png)

## Stages

1. `rtl/01_hamming` - Hamming distance between two bytes, built from half and
   full adders. Also outputs equal / within-threshold.
2. `rtl/02_secded` - SECDED encoder and decoder (4 data bits, 3 parity bits,
   1 overall parity bit). Purely combinational.
3. `rtl/03_button` - 2-flop synchronizer, debouncer, edge detector. One press
   gives exactly one 1-cycle pulse.
4. `rtl/04_serial` - transmitter and receiver FSMs: start bit, 8 data bits
   LSB first, stop bit. Both run off a shared bit tick.
5. `rtl/05_app` - LED controller (off / on / alternate / chase) and a status
   register that remembers what happened to the last frame.

Everything is on the single 100 MHz clock with synchronous reset. Slow things
(bit rate, debounce time, LED animation) use one-cycle enable ticks instead of
divided clocks. Counter widths come from parameters with `$clog2`, so the
testbenches use 4 clock cycles per bit and the board uses 10,000,000 (0.1 s
per bit, slow enough to see the serial line LED blink).

## Codeword

Even parity, position i is `codeword[i-1]`:

```
position:  8   7   6   5   4   3   2   1
bit:       p0  d0  d1  d2  p4  d3  p2  p1
```

The syndrome gives the position of a single error. p0 (parity over all 8
bits) tells a single error apart from a double one.

## Board tops

`board/serial_led_top` is the full system:

- `sw[3:0]` command (`00xx` picks LED mode 0-3), `sw[11:4]` error mask
- `btnC` send, `btnU` reset
- `led[7:0]` LED pattern
- `led[10..12]` serial line, tx busy, rx busy
- `led[13..15]` last frame was clean / corrected / rejected

![top level](docs/top_level.png)

`board/secded_top` shows the codec alone: switches set the data and an error
mask, LEDs show the corrected codeword and decoder flags, and the 7-segment
display shows error weight, syndrome, decoded data (dash if rejected) and the
input.

`board/hamming_top` loads two bytes through the same 8 switches (`sw[8]`
picks which one) and shows the differing bits on the LEDs and the distance on
the display.

The full system uses 124 LUTs and 132 flip-flops.

## Testbenches

All of them check their own outputs and print PASS/FAIL.

- `tb_hamming_distance8` - all 65,536 byte pairs at four thresholds
- `tb_secded_system` - every data word with no error, every 1-bit error and every 2-bit error (592 cases)
- `tb_button_conditioner` - short glitches, bouncy press and release, long hold, reset mid-press
- `tb_protected_transmitter` - frame timing at 2, 4 and 7 cycles per bit
- `tb_serial_loopback` - tx to rx with clean, corrected, rejected and badly framed words
- `tb_serial_led_top` - the board demo sequence in simulation

With Icarus Verilog installed:

```
./sim/run_all.sh
```

Loopback waveform. The first frames have 2-bit errors and get rejected, then
one with a 1-bit error is corrected, then clean frames:

![loopback waveform](docs/loopback_waveform.png)

Our state diagram for the transmitter, drawn during the lab:

<img src="docs/tx_fsm.jpg" width="550">

## Vivado

Make a project for `xc7a35tcpg236-1`, add `rtl/` and one folder from `board/`,
use that folder's `.xdc` as the constraints file, set the top module and
generate the bitstream.
