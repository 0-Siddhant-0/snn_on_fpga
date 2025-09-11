# SNN Hardware Implementation in Verilog

This directory contains the synthesizable Verilog HDL source code for the Spiking Neural Network. The design translates the mathematical model of the rate-coded SNN into a digital circuit optimized for FPGA implementation.

## Architecture Overview

The hardware implements a two-layer SNN (49-20-10) using 16-bit fixed-point arithmetic. The design philosophy prioritizes **resource efficiency** over maximum throughput, employing a **neuron-sequential** and **input-sequential** processing architecture.

At each of the $T$ timesteps, the system performs the following sequence:
1.  **Stochastic Spike Generation**: A bank of 49 parallel Pseudo-Random Number Generators (PRNGs) creates an input spike vector $\vec{s}_{in}(t)$ based on the stored pixel probabilities.
2.  **Layer 1 Processing**: The 20 neurons in the hidden layer are processed one by one. For each neuron, the input current is calculated, the membrane potential is updated, and a spike is generated if the potential exceeds the threshold. This produces the hidden spike vector $\vec{s}_{h}(t)$.
3.  **Layer 2 Processing**: The 10 output neurons are processed sequentially, taking $\vec{s}_ {h}(t)$ as input to produce the output spike vector $\vec{s}_{out}(t)$.
4.  **Spike Counting**: The spikes in $\vec{s}_{out}(t)$ are accumulated in 10 parallel counters.

After $T$ timesteps, the index of the counter with the highest value is chosen as the predicted digit.

### System Hierarchy

-   `master_top.v`: The top-level wrapper that integrates the SNN core with UART communication modules for interfacing with a host PC. It manages the data loading and result transmission protocol.
-   `snn_core_top.v`: The primary SNN engine. It contains a master Finite State Machine (FSM) that orchestrates the per-timestep inference pipeline described above.

<p align="center">
  <img src="../results/schematics/hierarchy_1.png" alt="System Hierarchy Diagram" width="75%">
  <br>
  <em>System hierarchy.</em>
</p>
---

## Core Modules & Logic

### Input Spike Generation (`/prng_input`)

Input images are represented by firing probabilities, which are used to generate stochastic spike trains via rate coding.

-   **`prob_buffer_49.v`**: A 49x9-bit RAM that stores the firing probabilities derived from the input image's pixel values.
-   **`prng_input.v`**: The spike generation engine. It instantiates 49 parallel 8-bit Linear Feedback Shift Registers (`lfsr_8bit.v`). In each cycle, it compares the 49 random numbers with the 49 probabilities to generate the input spike vector. A spike $s_i$ is generated if $\text{rand}() < p_i$.

### SNN Layer and Neuron Logic (`/snn_core`)

The network dynamics are implemented using fixed-point arithmetic. The core of each layer is the Integrate-and-Fire (IF) neuron model.

-   **`if_neuron_l1.v` & `if_neuron_l2.v`**: These modules implement the sequential Multiply-Accumulate (MAC) logic for a single neuron. For a given input spike vector $\vec{s}(t)$, it calculates the total input current $I(t)$ over approximately `num_inputs` clock cycles:

    ![Expression](https://latex.codecogs.com/svg.image?\color%7Bwhite%7D%7BI(t)%20=%20b%20+%20\sum_{i=0}^{N-1}%20w_i%20\cdot%20s_i(t)%7D)



    Since $s_i(t) \in \{0, 1\}$, this simplifies to summing the weights $w_i$ where the corresponding input $s_i(t)$ is active, plus a bias $b$.

-   **`snn_layer_1.v` & `snn_layer_2.v`**: These modules manage a full layer of neurons. An FSM iterates from `neuron 0` to `N-1`. In each iteration, it fetches the corresponding weights and bias from a Block RAM and triggers the `if_neuron` MAC module. Upon completion, it updates the neuron's membrane potential $V(t)$ and implements the firing logic:
    1.  **Integrate**: $V(t) \leftarrow V(t-1) + I(t)$
    2.  **Fire & Reset**:

        ![Expression](<https://latex.codecogs.com/png.image?%5Cdpi%7B200%7D%5Cbg_black%5Ccolor%7Bwhite%7D%20s_%7B%5Ctext%7Bout%7D%7D(t)%3D%5Cbegin%7Bcases%7D1%2C%20%26%20%5Ctext%7Bif%20%7D%20V(t)%20%5Cge%20V_%7B%5Ctext%7Bth%7D%7D%20%5C%5C0%2C%20%26%20%5Ctext%7Botherwise%7D%5Cend%7Bcases%7D>)



        If a spike is generated, the potential is reduced using reset-by-subtraction: $V(t) \leftarrow V(t) - V_{th}$.

The synaptic parameters (weights, biases, thresholds) are initialized into on-chip ROMs from the `.mem` files using the `$readmemh` system task.

### Readout Layer (`/readout_layer`)

-   **`output_spike_counter.v`**: Contains 10 parallel 8-bit counters that increment each time their corresponding output neuron fires.
-   **`argmax.v`**: A purely combinatorial module (pipelined over two stages for timing) that implements a Winner-Take-All (WTA) function. It continuously outputs the 4-bit index of the counter with the maximum value. This index is the final predicted digit.

### Fpga Design Implementation Report  
**Target Board:** Basys3 (xc7a35tcpg236-1)  
**Toolchain:** Xilinx Vivado v2025.1  
**Design Clock:** 100 MHz (10.0 ns period) 

### Timing summary (post-implementation)
- **Worst Negative Slack (WNS):** **+0.816 ns**  
- **Total Negative Slack (TNS):** 0 ns  
- **Failing Endpoints:** 0 / 8,140  
- **Clock:** `sys_clk_pin` (100 MHz, 50% duty cycle)  
- **Timing Corners Met:** Setup, Hold, Pulse Width — All Passing  

### Resource utilization (post-implementation)
| Resource       | Used  | Available | Utilization |
|----------------|-------|-----------|-------------|
| **LUTs**       | 9,775 | 20,800    | **47.00%**  |
| **LUTRAM**     | 12    | 9,600     | 0.13%       |
| **Flip-Flops** | 3,071 | 41,600    | **7.38%**   |
| **IOBs**       | 17    | 106       | 16.04%      |
| **BUFGs**      | 1     | 32        | 3.13%       |
| **DSPs**       | 0     | 90        | 0%          |
| **BRAMs**      | 0     | 50        | 0%          |


### Power Analysis
- **Total On-Chip Power:** **108 mW**  
- **Breakdown:**  
  - Static (PL): 72 mW  
  - I/O: 4 mW  
  - Logic: 8 mW  
  - Signals: 12 mW  
  - Clocks: 12 mW  
- **Junction Temperature:** ~2°C (simulated, low-activity scenario)  
- **Thermal Margin:** ~59.5°C (vs. 60°C max junction)
