# normalization.py

import numpy as np

class _ann_neuron:
    def __init__(self, layer_idx, weights, bias, activation_type='relu'):
        self.layer_idx = layer_idx
        self.weights = np.asarray(weights, dtype=np.float32)
        self.bias = float(bias)
        self.activation_type = activation_type
        self.output = 0.0

    def calculate(self, inputs):
        x = float(np.dot(self.weights, np.asarray(inputs, dtype=np.float32)) + self.bias)
        if self.activation_type == 'relu':
            self.output = max(0.0, x)
        else:  
            self.output = x

def find_max_activations(model, structure, analysis_data):

    hw, bh = model.get_layer('hidden').get_weights()
    ow, bo = model.get_layer('output').get_weights()
    ann_weights = np.array([*hw.T, *ow.T], dtype=object)
    ann_biases = np.concatenate((bh, bo))

    neuron_array = []
    k = 0
    for layer_idx in range(1, len(structure)):
        act_type = 'linear' if layer_idx == len(structure) - 1 else 'relu'
        for _ in range(structure[layer_idx]):
            neuron_array.append(_ann_neuron(layer_idx, ann_weights[k], ann_biases[k], act_type))
            k += 1

    max_activations = [0.0] * len(structure)
    max_activations[0] = 1.0 

    for sample in analysis_data:
        for layer_idx in range(1, len(structure)):
            if layer_idx == 1:
                inputs_for_this_layer = sample
            else:
                inputs_for_this_layer = [
                    n.output for n in neuron_array if n.layer_idx == layer_idx - 1
                ]

            for n in (neuron for neuron in neuron_array if neuron.layer_idx == layer_idx):
                n.calculate(inputs_for_this_layer)
                max_activations[layer_idx] = max(max_activations[layer_idx], abs(n.output))

    return max_activations

