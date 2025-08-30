# scaling.py

import numpy as np

def scale_ann_parameters(model, structure, max_activations):
    # data-based normalization to scale ann weights and biases for the snn
    #   w'_l = w_l * (max_act_{l-1} / max_act_l)
    #   b'_l = b_l / max_act_l
    # ensures that the maximum possible membrane potential in snn layer 'l'
    # remains bounded, ideally around 1.0 (the normalized threshold);
    # preserving the activation dynamics of the ann by balancing the synaptic weights relative
    # to the expected firing rates of the preceding and current layers

    num_layers = len(structure)
    weight_factors = [1.0] * (num_layers - 1)
    bias_factors = [1.0] * (num_layers - 1)

    for i in range(num_layers - 1):
        # add epsilon for numerical stability 
        denominator = max_activations[i + 1] + 1e-12
        weight_factors[i] = max_activations[i] / denominator
        bias_factors[i] = 1.0 / denominator

    hw, bh = model.get_layer('hidden').get_weights()
    ow, bo = model.get_layer('output').get_weights()
    ann_weights = np.array([*hw.T, *ow.T], dtype=object)
    ann_biases = np.concatenate((bh, bo))

    scaled_weights, scaled_biases = [], []
    neuron_idx = 0
    for layer_idx in range(1, num_layers):
        wf = weight_factors[layer_idx - 1]
        bf = bias_factors[layer_idx - 1]
        for _ in range(structure[layer_idx]):
            scaled_weights.append([w * wf for w in ann_weights[neuron_idx]])
            scaled_biases.append(ann_biases[neuron_idx] * bf)
            neuron_idx += 1
            
    # after scaling the firing threshold for all snn neurons becomes 1.0!
    snn_thresholds = [1.0] * (num_layers - 1)
    
    return scaled_weights, scaled_biases, snn_thresholds
