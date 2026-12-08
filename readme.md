# Custom PWM IP-Core with Nios II/e on Altera DE2 (Cyclone II)

This repository contains the hardware description (Verilog HDL), Qsys/Platform Designer system integration, and bare-metal C firmware for a custom **Pulse-Width Modulation (PWM) IP-Core** integrated via the **Avalon Memory-Mapped (Avalon-MM)** bus with a **Nios II/e (Economy)** soft-core processor on the **Altera DE2** development board (`EP2C35F672C6`).

---

## 📋 Table of Contents

- [System Architecture](#-system-architecture)
- [Hardware & Software Requirements](#-hardware--software-requirements)
- [Repository Structure](#-repository-structure)
- [PWM IP-Core Register Map](#-pwm-ip-core-register-map)
- [DE2 Board Pinout](#-de2-board-pinout)
- [Build & Deployment Guide](#-build--deployment-guide)
  - [1. Quartus II & Qsys Hardware Synthesis](#1-quartus-ii--qsys-hardware-synthesis)
  - [2. Nios II SBT for Eclipse Firmware](#2-nios-ii-sbt-for-eclipse-firmware)
- [Experimental Validation](#-experimental-validation)

---

## 🏗 System Architecture

The SoPC (System-on-a-Programmable-Chip) is clocked at **50 MHz** and interconnects the following blocks through the Avalon-MM fabric:

```text
+-----------------------------------------------------------------------+
|                       Altera DE2 (EP2C35F672C6)                       |
|                                                                       |
|  +---------------+        Avalon-MM Interconnect                      |
|  |  Nios II/e    |<----------------+----------------+                 |
|  |  Processor    |                 |                |                 |
|  +---------------+                 v                v                 |
|         ^                 +----------------+ +----------------+       |
|         | IRQ 0           | On-Chip Memory | |   JTAG UART    |       |
|  +---------------+        | (16 KB RAM)    | | (USB-Blaster)  |       |
|  |  JTAG Debug   |        +----------------+ +----------------+       |
|  +---------------+                 |                                  |
|                                    v                                  |
|                           +----------------+                          |
|                           |  Avalon PWM    |                          |
|                           |  IP-Core       |                          |
|                           | (Base: 0x5000) |                          |
|                           +----------------+                          |
|                                    | Conduit (pwm_out)                |
+------------------------------------|----------------------------------+
                                     +---> LEDG[0]    (PIN_AE22)
                                     +---> GPIO_0[0]  (PIN_D25 / JP1 Pin 1)
```

---

## 🛠 Hardware & Software Requirements

* **FPGA Development Kit:** Terasic / Altera DE2 (`Cyclone II EP2C35F672C6`, 672-pin FBGA, Speed Grade 6)
* **Programmer:** On-board USB-Blaster (JTAG)
* **EDA Toolchain:** Altera Quartus II Web/Subscription Edition **v13.0 / v13.0sp1** (last version supporting Cyclone II devices)
* **System Integration:** Qsys (included in Quartus II 13.0)
* **Embedded IDE:** Nios II Software Build Tools (SBT) for Eclipse

---

## 📂 Repository Structure

```text
├── avalon_pwm.v            # Custom PWM IP-Core RTL (Avalon-MM Slave + Conduit)
├── avalon_pwm_hw.tcl       # Qsys Component Editor packaging descriptor
├── nios_system.qsys        # Qsys system integration file
├── de2_nios_pwm.v          # Top-level Verilog module instantiating Qsys & I/Os
├── de2_nios_pwm.qpf        # Quartus II Project File
├── de2_nios_pwm.qsf        # Quartus II Settings & Pin Assignments File
├── software/
│   ├── pwm_app/            # Nios II C application source code (main.c)
│   └── pwm_app_bsp/        # Board Support Package (HAL & system.h)
└── README.md
```

---

## 🗺 PWM IP-Core Register Map

The `avalon_pwm` slave exposes four 32-bit word-aligned registers (`Address units = WORDS`) with full `chipselect` and `byteenable[3:0]` support.

**Default Base Address:** `0x00005000` (`AVALON_PWM_0_BASE` in `system.h`)

| Word Address (`avs_address`) | Byte Offset | Register Name | Access | Description |
| :---: | :---: | :--- | :---: | :--- |
| `2'b00` | `0x00` | `REG_PERIOD` | R/W | Total PWM carrier period in 50 MHz clock cycles ($T_{\text{cycles}} = \frac{50,000,000}{f_{\text{PWM}}}$). |
| `2'b01` | `0x04` | `REG_DUTY` | R/W | Active-high pulse width in clock cycles ($0 \le \text{DUTY} \le \text{PERIOD}$). |
| `2'b10` | `0x08` | `REG_CTRL` | R/W | Bit `[0]`: Output enable (`1` = active, `0` = counter reset & output forced low). |
| `2'b11` | `0x0C` | `REG_COUNTER` | R | Live 32-bit internal sawtooth counter value (for debugging). |

---

## 📌 DE2 Board Pinout

| Top-Level Port | FPGA Pin | I/O Standard | Board Component / Header |
| :--- | :---: | :---: | :--- |
| `CLOCK_50` | `PIN_N2` | 3.3-V LVTTL | On-board 50 MHz Oscillator |
| `KEY[0]` | `PIN_G26` | 3.3-V LVTTL | Pushbutton `KEY0` (Active-Low System Reset) |
| `LEDG[0]` | `PIN_AE22` | 3.3-V LVTTL | Green LED `LEDG0` (Visual Duty Cycle Indicator) |
| `GPIO_0[0]` | `PIN_D25` | 3.3-V LVTTL | Expansion Header **JP1 — Pin 1** (Oscilloscope Probe) |
| `GND` | — | — | Expansion Header **JP1 — Pin 12** (Oscilloscope Ground) |

---

## 🚀 Build & Deployment Guide

### 1. Quartus II & Qsys Hardware Synthesis

1. Clone this repository into a directory path **without spaces or special characters** (e.g., `C:\Projects\de2_nios_pwm`).
2. Open `de2_nios_pwm.qpf` in **Quartus II 13.0sp1**.
3. Open **Qsys** (`Tools > Qsys`), load `nios_system.qsys`, verify `0 Errors`, and click **Generate > Generate HDL...** (Verilog).
4. Back in Quartus II, ensure `nios_system/synthesis/nios_system.qip` is included in the project files and run **Processing > Start Compilation**.
5. Connect the DE2 board via USB-Blaster, power it on, open **Tools > Programmer**, load `output_files/de2_nios_pwm.sof`, and click **Start**.

### 2. Nios II SBT for Eclipse Firmware

1. Open **Tools > Nios II Software Build Tools for Eclipse**.
2. Create a **Nios II Application and BSP from Template** using `nios_system.sopcinfo` and the **Hello World Small** template.
3. Right-click the BSP project $\rightarrow$ **Nios II > BSP Editor...**, verify `stdin`/`stdout`/`stderr` are mapped to `jtag_uart_0`, and click **Generate**.
4. Copy the C source code from `software/pwm_app/` into your application project and click **Build Project** to generate `pwm_app.elf`.
5. Right-click the application project $\rightarrow$ **Run As > Nios II Hardware** (refresh the USB-Blaster target connection if prompted).

---

## 🔬 Experimental Validation

* **JTAG Console:** Prints `"PWM ativo no endereco 0x5000"` upon startup.
* **Visual Feedback (`LEDG[0]`):** Smoothly fades in and out as the firmware sweeps the duty cycle from `0%` to `100%` at `1 kHz`.
* **Oscilloscope Measurement (`GPIO_0[0]`):** Probing **JP1 Pin 1** (`PIN_D25`) referenced to **JP1 Pin 12** (`GND`) displays a `3.3 V`, `1 kHz` square wave with real-time pulse-width modulation.
* **Hardware Reset (`KEY[0]`):** Pressing `KEY0` immediately pulls the PWM output to `0 V` and restarts the Nios II/e processor.