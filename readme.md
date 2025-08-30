# Spiking Neural Network for MNIST Classification on an FPGA

End to end process of converting a conventional Artificial Neural Network (ANN) to a rate-coded Spiking Neural Network (SNN) and its subsequent implementation and verification on a Xilinx Artix-7 FPGA. The project focuses on the principles of ANN-to-SNN conversion, fixed-point hardware design, and real-time inference.

<table>
  <tr>
    <td width="50%" align="center">
      <br><br>
      <img src="results/vid/demo_animation.gif" alt="SNN Demo Animation" width="98%">
      <br>
      <em>Real Time SNN Inference(gif)</em>
    </td>
        <td width="50%" align="center">
      <a href="results/vid/demo_video.mp4" title="Click to Play Video">
        <img src="results/real_time_pred/real_time_hardware_demo.png" alt="SNN Demo Video" width="98%">
      </a>
      <br>
      <em>Video Demo(Link to mp4)</em>
    </td>
  </tr>
</table>

*A real-time inference result captured from the Basys 3 board, showing the input '7' and the corresponding correct prediction on the 7-segment display.*

---

The project implements a two-layer SNN (49-20-10) for classifying downsampled MNIST digits. The conversion from a trained ANN is achieved through a data-based normalization technique that maps continuous ReLU activations to the firing rates of Integrate-and-Fire (IF) neurons. The entire network, including neuron dynamics and synaptic weights, is realized in Verilog using 16-bit fixed-point arithmetic (`Q8.8`).

The hardware architecture is designed to be resource-efficient, employing a neuron-sequential processing scheme. A Python test environment provides a bit-accurate simulation of the SNN and communicates with the FPGA over UART to verify the hardware's functional correctness against the software model.

The workflow bridges the gap between high-level machine learning frameworks and low-level hardware implementation:

1.  **ANN Training & Conversion (`/ann_to_snn`)**: A standard MLP is trained in TensorFlow. Its parameters are then scaled using data-based normalization to ensure functional equivalence with an SNN. This process is detailed in the [ANN-to-SNN README](ann_to_snn/readme.md).

2.  **Hardware Implementation (`/verilog_modules`)**: The normalized SNN model is implemented in Verilog HDL. The design is modular and synthesizable, targeting FPGA platforms for efficient, parallelizable inference. The hardware architecture is detailed in the [Verilog Modules README](verilog_modules/readme.md).

3.  **Verification**: The Python testbench generates input spike trains, simulates the SNN to produce expected outputs, and sends the same input to the FPGA. The hardware's output is then compared against the simulation to calculate accuracy and model agreement.

---

## Results & Analysis

### Hardware Implementation Summary

The Verilog design was synthesized and implemented for a Xilinx Artix-7 FPGA (xc7a35tcpg236-1). The resource-optimized architecture results in low logic utilization, leaving ample room for more complex models.

<p align="center">
  <img src="verilog_modules/block_diagram_top.png" alt="Block Diagram" width="80%">
  <br>
  <em>Block diagram of the SNN hardware system</em>
</p>

<br>

<table>
  <tr>
    <td width="50%" align="center">
      <img src="results/schematics/utilization_summary.png" alt="FPGA Utilization" width="98%">
      <br>
      <em>Post-implementation resource utilization summary</em>
    </td>
    <td width="50%" align="center">
      <img src="results/schematics/full_schematics.png" alt="Full Schematics" width="98%">
      <br>
      <em>Hardware schematic</em>
    </td>
  </tr>
</table>

### SNN Activity Visualization

The Python simulation allows for detailed analysis of the network's internal dynamics for any given input digit. Below are examples of correct and incorrect classifications, visualizing the input spike raster, the membrane potential of the 10 output neurons over 128 timesteps, and the final spike counts used for decision-making.

| Correct Classification (True: 4, Pred: 4) | Incorrect Classification (True: 3, Pred: 8) |
| :--------------------------------------------------------------------------: | :--------------------------------------------------------------------------: |
| ![Correct Prediction](results/predictions/snn_activity_true_4_pred_4.png) | ![Incorrect Prediction](results/predictions/snn_activity_true_3_pred_8.png) |

---

- **Accuracy**: SNN closely matches ANN performance (≈ MNIST baseline).  
- **FPGA Verification**: UART-based inference confirms consistency between Python simulation and hardware.  
- **Visualizations**:  
  - Example activity plots and decision spike counts in [`results/predictions/`](results/predictions/).  
  - Real-time classification demo on Basys3 FPGA [`results/real_time_pred/`](results/real_time_pred/).  
  - Block diagram and hardware schematics of all components in [`results/schematics/`](results/schematics/).

