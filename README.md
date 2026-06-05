\# TinyJAMBU Hardware Implementation (Verilog)



A clean, synthesize-ready, 32-bit parallel hardware implementation of the \*\*TinyJAMBU\*\* Lightweight Cryptography (LWC) Authenticated Encryption with Associated Data (AEAD) algorithm.



This repository contains the RTL (Register Transfer Level) design and a comprehensive SystemVerilog testbench designed to verify the core against the official NIST LWC Known Answer Tests (KATs).



\## Features



\* \*\*High Performance:\*\* Utilizes a 32-bit parallelized Non-Linear Feedback Shift Register (NLFSR). This reduces the permutation cycle count by 32x compared to a bit-serial implementation (e.g., 1024 steps complete in 32 clock cycles).

\* \*\*Clean Architecture:\*\* Strict separation of the datapath and control logic (FSM), following VLSI best practices to ensure a clean, glitch-free synthesis without inferred latches.

\* \*\*Standard Handshaking:\*\* Uses a standard `ready`/`valid` interface for easy integration into AXI4-Stream wrappers or larger System-on-Chip (SoC) environments.

\* \*\*Partial Block Support:\*\* Natively supports partial final blocks via the `valid\_bytes` configuration signal.



\## Repository Structure



| File | Description |

| :--- | :--- |

| `tinyjambu\_top.v` | Top-level wrapper integrating the datapath and controller. |

| `tinyjambu\_datapath.v` | The main shift registers (128-bit State, 128-bit Key) and XOR logic. |

| `tinyjambu\_nlfsr32.v` | Combinational logic for the 32-bit parallel NLFSR state update. |

| `tinyjambu\_ctrl.v` | Finite State Machine (FSM) tracking 1024/640 cycle permutations and frame bits. |

| `tb\_tinyjambu\_top.sv` | SystemVerilog testbench with automated handshaking and KAT validation. |



\## Interface Signals



\### Control \& Handshaking

\* `clk` / `rst`: System clock and synchronous reset.

\* `start`: Pulses high for 1 cycle to initiate an encryption operation and load the key.

\* `data\_valid` / `ready`: Valid/Ready handshake for feeding Nonce, AD, and PT words.

\* `out\_valid`: Asserted when `cipher\_out` or `tag\_out` contains valid data.



\### Configuration (Set alongside `data\_valid`)

\* `has\_ad` / `has\_pt`: High if the current operation includes Associated Data or Plaintext.

\* `is\_last\_blk`: High during the final 32-bit word transfer of the AD or PT phase.

\* `valid\_bytes \[1:0]`: Indicates the number of valid bytes in the final block (used when `is\_last\_blk` is high). `00` implies a full 4-byte word.



\### Data

\* `key\_in \[127:0]`: 128-bit encryption key (loaded when `start` is high).

\* `data\_in \[31:0]`: 32-bit input word for Nonce, AD, or PT.

\* `cipher\_out \[31:0]`: 32-bit output Ciphertext word.

\* `tag\_out \[31:0]`: 32-bit output Tag word (output in two consecutive cycles at the end of the operation).



\## Simulation \& Testing



A robust SystemVerilog testbench (`tb\_tinyjambu\_top.sv`) is provided. It uses a Bus Functional Model (BFM) approach with automated tasks to handle the `ready`/`valid` handshaking.



\### Running NIST KATs



1\. Open the NIST `LWC\_AEAD\_KAT\_128\_96.txt` file.

2\. Locate the test vectors you wish to verify.

3\. Insert the Hex strings into the `kat\_vector\_t test\_vectors` array in the testbench. Note that TinyJAMBU processes data in 32-bit chunks, so arrange your hex strings into 32-bit words appropriately.

4\. Run the simulation in Vivado, ModelSim, Verilator, or your preferred SystemVerilog simulator.



The testbench will automatically assert inputs, wait for the FSM, compare the generated Ciphertext against the expected CT on the fly, and finally verify the 64-bit MAC Tag.



\## References



\* \[TinyJAMBU Official Specification](https://csrc.nist.gov/CSRC/media/Projects/lightweight-cryptography/documents/finalist-round/updated-spec-doc/tinyjambu-spec-final.pdf)

\* \[NIST Lightweight Cryptography Project](https://csrc.nist.gov/projects/lightweight-cryptography)

