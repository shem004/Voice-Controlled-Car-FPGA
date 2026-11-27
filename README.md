# Voice Controlled Car with FPGA

A small robot car that you drive by **speaking to your phone**, written entirely in **Verilog** for an FPGA.

You say "Go", "Turn left", "Backward" or "Stop" into a phone app. The app sends the command over **Bluetooth**, the FPGA decodes it, and it drives the motors. An **ultrasonic sensor** on the front stops the car automatically when something gets too close.

Built as the Team 5 final project for the *Hardware Design and Lab* course at National Tsing Hua University (NTHU).

🎥 **Demo video:** [watch on Google Drive](https://drive.google.com/file/d/1TG-X3NpXacD52HzgjR_VopB0kw-83IXD/view?usp=sharing)

---

## Table of Contents

- [How It Works](#how-it-works)
- [Hardware](#hardware)
- [Voice Commands](#voice-commands)
- [Module Breakdown](#module-breakdown)
- [Board Outputs (LEDs and Display)](#board-outputs-leds-and-display)
- [Project Structure](#project-structure)
- [Simulation (no FPGA needed)](#simulation-no-fpga-needed)
- [Building for the FPGA](#building-for-the-fpga)
- [Limitations and Ideas](#limitations-and-ideas)

---

## How It Works

```mermaid
flowchart LR
    A[Phone voice app] -- Bluetooth --> B[HC-06 module]
    B -- UART 9600 baud --> C[bluetooth.v<br/>UART receiver]
    S[HC-SR04 sensor] -- echo --> D[sonic.v<br/>distance + stop]
    D -- trig --> S
    C -- RxData 8-bit --> E[Team_5 top<br/>command FSM]
    D -- stop --> E
    E -- mode --> F[motor.v<br/>direction + PWM]
    F --> G[L298N driver] --> H[Gear motors]
    E --> I[LEDs + 7-segment]
```

1. **Speak:** the voice app turns speech into text and sends it as serial data over Bluetooth.
2. **Receive:** the HC-06 module passes that data to the FPGA as a UART signal on `RxD`. The `bluetooth` module rebuilds each byte (`RxData`).
3. **Decide:** the top module `Team_5` compares `RxData` with known values and picks a movement mode: Go, Back, Left, Right or Stop.
4. **Drive:** the `motor` module converts the mode into motor directions (`IN1`–`IN4`) and PWM speed signals for the L298N driver.
5. **Stay safe:** the `sonic_top` module measures the distance in front of the car. If an object is closer than about **20 cm**, it raises `stop`. That forces the car to stop and makes the LEDs and display blink until the path is clear.

## Hardware

| Component | Role |
|---|---|
| FPGA board (100 MHz clock, 16 LEDs, 4-digit 7-segment, Pmod headers), e.g. Digilent Basys 3 | Runs all the logic |
| HC-06 Bluetooth module | Receives commands from the phone (UART, 9600 baud) |
| *Arduino Voice Control* app (Android) | Converts speech to Bluetooth serial data |
| HC-SR04 ultrasonic sensor | Front obstacle detection |
| L298N motor driver | Powers the motors from the FPGA's control signals |
| 2 × DC gear motors + car chassis | Movement |

## Voice Commands

The app doesn't send clean ASCII words that are easy to match. Instead, the team said each command many times and wrote down the byte value the FPGA received, shown live on the 7-segment display. Each command is therefore matched by **one or more byte values**:

| Say | Received `RxData` value(s) | What the car does |
|---|---|---|
| **"Go"** | 111 | Drives forward |
| **"Turn left"** | 247, 116 | Pivots left for ~0.5 s, then drives forward |
| **"Turn right"** | 186, 255 | Pivots right for ~0.5 s, then drives forward |
| **"Backward"** | 251, 237, 178, 181 | Drives in reverse |
| **"Stop"** | 112, 184, 56 | Stops |
| *anything else* | — | Stops (safe default) |

### Movement State Machine

```mermaid
stateDiagram-v2
    [*] --> Stop
    Stop --> Go: 111
    Stop --> Left: 247 / 116
    Stop --> Right: 186 / 255
    Stop --> Back: 251 / 237 / 178 / 181
    Go --> Left: 247 / 116
    Go --> Right: 186 / 255
    Go --> Back: 251 / 237 / 178 / 181
    Go --> Stop: 112 / 184 / 56
    Back --> Go: 111
    Back --> Left: 247 / 116
    Back --> Right: 186 / 255
    Back --> Stop: 112 / 184 / 56
    Left --> Go: after ~0.5 s turn
    Right --> Go: after ~0.5 s turn
    Go --> Stop: obstacle < 20 cm
    Back --> Stop: obstacle < 20 cm
    Left --> Stop: obstacle < 20 cm
    Right --> Stop: obstacle < 20 cm
```

Internally, each mode is a 3-bit code:

| Mode | Code |
|---|---|
| Stop | `000` |
| Right | `001` |
| Left | `010` |
| Go | `011` |
| Back | `100` |

## Module Breakdown

### `src/final_project.v` — Top module `Team_5`

Connects all the other modules and contains the command logic.

- **Command decoding:** on every clock edge, it checks `RxData` against the table above and sets `mode`.
- **Timed turns:** a left or right command starts the `Turning_time` counter. The car pivots until the counter's output goes high (~0.5 s at 100 MHz). Then the `turn` flag is set and the car continues forward. The counter pauses while an obstacle is detected.
- **Obstacle override:** if `stop` from the sonic module is high, `mode` is forced to Stop and the blink timer (`Timer`) is enabled.
- **Display data:** splits `RxData` into decimal digits (`RxData % 10`, `/10 % 10`, …) for the 7-segment display.

Also contains two small counter modules:
- `Turning_time` — counts to 100,000,000 (1 s). Its output is high during the second half, which sets the turn length.
- `Timer` — a free-running 27-bit counter. Its top bit toggles about every 1.3 s, which drives the blinking warning.

### `src/bluetooth.v` — UART Receiver

Reads the serial data stream from the HC-06.

- **Settings:** 9600 baud, 8 data bits, no parity, 1 stop bit (8N1).
- **4× oversampling:** the 100 MHz clock is divided by `100,000,000 / (9600 × 4) ≈ 2604`, so the receiver samples each bit 4 times.
- **Two-state FSM:**
  - `IDLE` waits for the line to go low (the start bit).
  - `SAMPLE` shifts in one sample near the middle of each bit and counts 10 bits (start + 8 data + stop).
- The received byte is `Rx_shifter[8:1]`, exposed as `RxData`.

### `src/sonic.v` — Ultrasonic Distance Sensor (HC-SR04)

| Sub-module | Function |
|---|---|
| `TrigSignal` | Sends a 10 µs trigger pulse every 100 ms |
| `div` | Divides 100 MHz down to a 1 MHz clock (1 tick = 1 µs) |
| `PosCounter` | Three-state FSM that measures how long `echo` stays high |
| `sonic_top` | Connects the sub-modules and outputs `stop` |

`PosCounter` states:
- `S0` (idle) waits for the echo's rising edge.
- `S1` (counting) counts µs until the echo's falling edge.
- `S2` (store) saves the count and returns to `S0`.

Sound travels about 1 cm and back in 58 µs. The module computes `distance = count × 100 / 58` in units of 0.01 cm, and asserts `stop` when `distance < 2000`, i.e. **closer than 20 cm**.

### `src/motor.v` — Motor Control

- **Direction:** each mode sets two bits per motor for the L298N inputs: `10` = forward, `01` = backward, `00` = off.
  - Forward and backward drive both wheels the same way.
  - Left and right spin the wheels in opposite directions to pivot in place.
- **Speed:** `PWM_gen` creates a **25 kHz** PWM signal with a duty cycle of `750 / 1024 ≈ 73 %` for both wheels. Stop sets the duty cycle to 0.

### `src/SevenSegment.v` — 4-Digit Display Driver

- **Multiplexing:** uses a 20-bit refresh counter to light one digit at a time fast enough that all four look lit (`an[3:0]`).
- **Decoding:** converts each 4-bit value to segment patterns (`DISPLAY[6:0]`, active low).
- **Symbols:** values 0–9 are digits, `10` shows a dash `-`, and `11` is blank. The obstacle warning alternates between those last two.

## Board Outputs (LEDs and Display)

| Output | Meaning |
|---|---|
| `LED[15:13]` | Current mode code (see table above) |
| `LED[12:2]` | Blink together while an obstacle is detected |
| `LED[1]` | `turn` — the current turn has finished |
| `LED[0]` | `clk_turn_en` — a turn is in progress |
| 7-segment | Normally shows the decimal digits of the last received byte. Shows blinking dashes `- - - -` when an obstacle is detected. |

Because the display shows each received byte, you can **add new voice commands**:
1. Say the new phrase.
2. Read the number on the display.
3. Add that value to the `if` / `else if` chain in `final_project.v`.

## Project Structure

```
.
├── README.md
├── src/
│   ├── final_project.v   # Top module Team_5 + Timer + Turning_time
│   ├── bluetooth.v       # UART receiver for the HC-06
│   ├── sonic.v           # HC-SR04 trigger, echo timing, stop signal
│   ├── motor.v           # Direction control + PWM generator
│   └── SevenSegment.v    # 4-digit 7-segment multiplexer
└── sim/
    └── tb_Team_5.v       # Testbench (simulates Bluetooth + sensor)
```

## Simulation (no FPGA needed)

The testbench `sim/tb_Team_5.v` acts as the phone and the sensor:
- It sends real UART bytes at 9600 baud on `RxD`.
- It creates echo pulses that represent a far or near object.
- It checks the mode LEDs and motor pins after each command.

Install [Icarus Verilog](https://steveicarus.github.io/iverilog/):

```bash
# macOS
brew install icarus-verilog
# Ubuntu / Debian
sudo apt install iverilog
```

Run:

```bash
iverilog -g2005 -o sim/tb.vvp sim/tb_Team_5.v src/*.v
vvp sim/tb.vvp
```

Expected output:

```
PASS  Go  mode=011  IN1-4=1010
PASS  Backward  mode=100  IN1-4=0101
PASS  Stop  mode=000  IN1-4=0000
PASS  Left  mode=010  IN1-4=1001
PASS  Right  mode=001  IN1-4=0110
PASS  Go  mode=011  IN1-4=1010
PASS  Obstacle  mode=000  IN1-4=0000
ALL TESTS PASSED
```

## Building for the FPGA

1. Create a new project in **Xilinx Vivado** for your board, and add all files from `src/`.
2. Set **`Team_5`** as the top module.
3. Add a constraints file (`.xdc`) that maps these ports to your board's pins:

   | Port | Direction | Connects to |
   |---|---|---|
   | `clk` | in | 100 MHz board clock |
   | `rst` | in | A push button or switch |
   | `RxD` | in | HC-06 **TX** pin |
   | `echo` | in | HC-SR04 **Echo** (level-shift 5 V → 3.3 V) |
   | `trig` | out | HC-SR04 **Trig** |
   | `IN1`, `IN2` | out | L298N left motor direction |
   | `IN3`, `IN4` | out | L298N right motor direction |
   | `left_pwm`, `right_pwm` | out | L298N **ENA** / **ENB** |
   | `LED[15:0]` | out | Board LEDs |
   | `an[3:0]`, `DISPLAY[6:0]` | out | 7-segment anodes / segments |

4. Run Synthesis → Implementation → Generate Bitstream, then program the board.
5. Pair your phone with the HC-06 (default PIN is usually `1234`), open the voice app, connect, and start talking.

## Limitations and Ideas

- **Speech recognition is unreliable:** sometimes you have to say a command twice. Matching on raw byte values is fragile, and a better approach could parse full text strings or use an ML-based keyword detector.
- **Fixed speed:** both motors always run at ~73 % duty. Voice commands like "faster" or "slower" could change the PWM duty.
- **Fixed turn length:** turns are timed (~0.5 s), not angle-based. A gyroscope or wheel encoders would make turns more precise.
- **Front sensing only:** there's no obstacle detection when reversing.
