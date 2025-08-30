# test_fpga.py

import time
import serial
import numpy as np
import tensorflow as tf
from snn_neurons import if_neuron
from quantization import load_quantized_params_from_mems
from data_processing import maxpool_images, pixels_to_q_firing_probs, generate_bernoulli_spikes

network_structure = [49, 20, 10]
timesteps = 128
bit_width = 16
frac_bits = 8
fp_factor = 1 << frac_bits
seed = 123
num_test_images = 1000
uart_port = "/dev/ttyUSB1"
uart_baud = 115200

def run_python_snn_inference(x_test_q, y_test):
    rng = np.random.default_rng(seed)
    w1, b1, w2, b2, thresholds = load_quantized_params_from_mems(network_structure, bit_width)
    
    layer1 = [if_neuron(w1[i], b1[i], thresholds[0]) for i in range(network_structure[1])]
    layer2 = [if_neuron(w2[i], b2[i], thresholds[1]) for i in range(network_structure[2])]

    predictions = []
    for i in range(len(x_test_q)):
        for n in layer1: n.reset()
        for n in layer2: n.reset()
        
        input_spikes = generate_bernoulli_spikes(x_test_q[i], timesteps, rng, fp_factor)
        
        for t in range(timesteps):
            l1_spikes = np.array([n.step(input_spikes[:, t]) for n in layer1])
            _ = [n.step(l1_spikes) for n in layer2]
            
        output_counts = np.array([n.n_spikes for n in layer2])
        predictions.append(np.argmax(output_counts))
            
    return np.array(predictions, dtype=np.int32)

def run_fpga_inference(pooled_images_u8):
    predictions = []
    with serial.Serial(uart_port, uart_baud, timeout=2.0) as ser:
        ser.reset_input_buffer()
        time.sleep(0.1)
        
        for i, image_data in enumerate(pooled_images_u8):
            # send image packet: start_byte + timesteps + pixel_data
            ts_msb = (timesteps >> 8) & 0xFF
            ts_lsb = timesteps & 0xFF
            packet = bytes([0xAA, ts_msb, ts_lsb]) + bytes(image_data)
            ser.write(packet)

            # read result packet: start_byte + counts + label + end_byte
            while ser.read(1)[0] != 0xCC: pass # wait for start byte
            _ = ser.read(10) # ignore the 10 count bytes
            label_byte = ser.read(1)
            if ser.read(1)[0] != 0xDD: raise RuntimeError("uart end byte mismatch")
            
            predictions.append(label_byte[0] & 0x0F) # label -> lower 4 bits.
            print(f"\rtesting fpga: image {i+1}/{len(pooled_images_u8)}", end="")
    print()
    return np.array(predictions, dtype=np.int32)

def main():
    (_, _), (x_test, y_test) = tf.keras.datasets.mnist.load_data()
    x_test, y_test = x_test[:num_test_images], y_test[:num_test_images]

    x_pooled_u8 = maxpool_images(x_test)
    x_q_probs = pixels_to_q_firing_probs(x_pooled_u8, fp_factor)
    
    print(f"python snn simulation on {num_test_images} images...")
    py_preds = run_python_snn_inference(x_q_probs, y_test)
    py_acc = np.mean(py_preds == y_test)
    print(f"python snn accuracy: {py_acc:.4f}")

    try:
        fpga_preds = run_fpga_inference(x_pooled_u8)
        fpga_acc = np.mean(fpga_preds == y_test)
        agreement = np.mean(py_preds == fpga_preds)
        
        print("\n--- comparison summary ---")
        print(f"python accuracy: {py_acc:.4f}")
        print(f"fpga accuracy:   {fpga_acc:.4f}")
        print(f"agreement:       {agreement:.4f}")

    except Exception as e:
        print(f"\nfpga test failed: {e}")
        print("(is the board connected to the right port and programmed?)")

if __name__ == "__main__":
    main()
