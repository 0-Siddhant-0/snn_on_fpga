# quantization.py

import numpy as np

def float_to_q_hex(value, bit_width, fp_factor):
    # float -> two's complement hex string(fp format)
    scaled_int = int(round(value * fp_factor))
    if scaled_int < 0:
        # -ve no. two's complement = (2^bit_width) + number.
        scaled_int += (1 << bit_width)
    mask = (1 << bit_width) - 1
    return f"{scaled_int & mask:0{bit_width//4}x}"

def q_hex_to_int(hex_str, bit_width): 
    value = int(hex_str, 16)
    sign_bit_is_set = value & (1 << (bit_width - 1))
    if sign_bit_is_set:
        value -= (1 << bit_width)
    return int(value)

def save_quantized_params_to_mems(weights, biases, thresholds, structure, bit_width, fp_factor):
    # saves parameters to .mem files as hex strings
    # weights
    with open('weights_layer1.mem', 'w') as f1, open('weights_layer2.mem', 'w') as f2:
        for i, w_list in enumerate(weights):
            target_file = f1 if i < structure[1] else f2
            for w in w_list:
                target_file.write(float_to_q_hex(w, bit_width, fp_factor) + '\n')
    # biases
    with open('biases_layer1.mem', 'w') as f1, open('biases_layer2.mem', 'w') as f2:
        for i, b in enumerate(biases):
            target_file = f1 if i < structure[1] else f2
            target_file.write(float_to_q_hex(b, bit_width, fp_factor) + '\n')
    # thresholds
    with open('thresholds.mem', 'w') as f:
        for v in thresholds:
            f.write(float_to_q_hex(v, bit_width, fp_factor) + '\n')

def load_quantized_params_from_mems(structure, bit_width):
    # loads parameters for testing
    # weights
    w1_hex = np.loadtxt('weights_layer1.mem', dtype=str).flatten()
    w2_hex = np.loadtxt('weights_layer2.mem', dtype=str).flatten()
    w1 = np.array([q_hex_to_int(h, bit_width) for h in w1_hex], dtype=np.int32).reshape(structure[1], structure[0])
    w2 = np.array([q_hex_to_int(h, bit_width) for h in w2_hex], dtype=np.int32).reshape(structure[2], structure[1])
    # biases
    b1_hex = np.loadtxt('biases_layer1.mem', dtype=str).flatten()
    b2_hex = np.loadtxt('biases_layer2.mem', dtype=str).flatten()
    b1 = np.array([q_hex_to_int(h, bit_width) for h in b1_hex], dtype=np.int32)
    b2 = np.array([q_hex_to_int(h, bit_width) for h in b2_hex], dtype=np.int32)
    # thresholds
    th_hex = np.loadtxt('thresholds.mem', dtype=str).flatten()
    thresholds = np.array([q_hex_to_int(h, bit_width) for h in th_hex], dtype=np.int32)
    return w1, b1, w2, b2, thresholds
