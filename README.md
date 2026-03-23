# 🚗 Car Model Auto-Centering System
> **Embedded Systems Course Project** — University of Jordan, Department of Computer Engineering

---

## 📋 Project Overview

An autonomous car-centering system implemented on the **PIC16F877A** microcontroller. The car is placed anywhere between two walls 100 cm apart and automatically drives itself to the exact midpoint (50 cm from each wall) using two ultrasonic sensors, then stops.

The entire system is written in **PIC Assembly language** and simulated in **Proteus**.

---

## 🎯 Features

| Feature | Description |
|---|---|
| 🔊 Dual Ultrasonic Sensing | HC-SR04 sensors at front and rear measure distances to each wall |
| ⚙️ DC Motor Control | H-Bridge (L293D) drives motor forward or backward toward center |
| 💡 LED Barograph | 10-segment LED display shows car position in 10 cm steps |
| 🔢 7-Segment Display | Shows the measured distance value numerically |
| 🛑 Brake Button | Push-button (interrupt-driven) halts movement instantly |
| ⏱️ Timer-Based Measurement | Timer1 (16-bit) measures ultrasonic echo pulse width |
| ⚡ Interrupt-Driven | All critical events (brake, timer overflow) handled via ISRs |

---

## 🧠 How It Works

```
START
  │
  ▼
Send 10µs trigger pulse → HC-SR04 front sensor
  │
  ▼
Timer1 starts → measures echo pulse width
  │
  ▼
Distance = Timer ticks ÷ 58  (formula: distance in cm)
  │
  ▼
Is distance == 50 cm?
  ├── YES → Stop motor, update barograph, loop
  └── NO  → distance < 50? → Move FORWARD
             distance > 50? → Move BACKWARD
  │
  ▼
Update 7-segment display & LED barograph
  │
  ▼
LOOP
```

**Brake Interrupt (RB0):** Any time the push button is held, an external interrupt fires and the motor is stopped immediately, regardless of position. Released → resumes centering.

---

## 🔌 Pin Mapping (PIC16F877A)

| Pin | Direction | Function |
|---|---|---|
| RB0 | Input | Brake push-button (external interrupt) |
| RB1 | Output | Ultrasonic trigger signal |
| RB2 | Input | Ultrasonic echo signal |
| RB3 | Output | Motor direction A (H-Bridge IN1) |
| RB4 | Output | Motor direction B (H-Bridge IN2) |
| RB5 | Output | 7-segment display driver — units digit |
| RB6 | Output | 7-segment display driver — tens digit |
| RB7 | Output | Barograph overflow bit (9th/10th LED) |
| RC[0–6] | Output | 7-segment display segments |
| RC7 | Output | Barograph overflow bit |
| RD[0–7] | Output | LED Barograph (8 segments) |

---

## 📐 Distance Calculation

The HC-SR04 returns an echo pulse whose width (in microseconds) = distance × 58.

```
Distance (cm) = Echo pulse width (µs) ÷ 58
```

Since PIC16 assembly has no hardware divide, a **repeated-subtraction division algorithm** was implemented:

```
quotient = 0
WHILE (TimerHL >= 58):
    TimerHL -= 58
    quotient++
RETURN quotient
```

---

## 💡 LED Barograph Logic

The 10-LED barograph represents position from 0–100 cm in 10 cm steps:

- **Lit LEDs** = tens digit of distance from the rear wall
- **Off LEDs** = remaining distance to the front wall

| Distance | LEDs lit |
|---|---|
| 20 cm | 2 of 10 |
| 50 cm | 5 of 10 (centered) |
| 90 cm | 9 of 10 |

---

## 🛠️ Hardware & Software

| Tool | Version/Model |
|---|---|
| Microcontroller | PIC16F877A |
| Sensor | HC-SR04 Ultrasonic (×2) |
| Motor Driver | L293D H-Bridge |
| Simulation | Proteus ISIS |
| IDE / Assembler | MPLAB IDE v8.92 |
| Language | PIC Assembly |

---

## 📁 Repository Structure

```
📦 car-centering-system/
├── 📄 README.md                  ← You are here
├── 📄 Project.asm               ← Full PIC assembly source code
└── 📄 requirements.pdf           ← Original project specification (Dr. Ashraf Suyyagh)
```

---

## 🚀 Running the Simulation

1. Open **MPLAB IDE v8.92** and load `Project.asm`
2. Build the project → a `.hex` file is generated in the project folder
3. Open **Proteus**, build the circuit per the pin mapping above
4. Double-click the PIC16F877A in Proteus → load the `.hex` file
5. Run simulation — use the HC-SR04 arrow buttons to change distance values
6. Press the push-button to test the brake interrupt

---

## 📖 Course Info

- **University:** University of Jordan
- **Department:** Computer Engineering
- **Course:** Embedded Systems
- **Instructor:** Dr. Ashraf Suyyagh
- **Year:** 2023–2024
