# visualize.py

import numpy as np
import tensorflow as tf
import matplotlib.pyplot as plt

from snn_neurons import traceable_if_neuron
from quantization import load_quantized_params_from_mems
from data_processing import maxpool_images, pixels_to_q_firing_probs, generate_bernoulli_spikes

network_structure = [49, 20, 10]
timesteps = 128
bit_width = 16
frac_bits = 8
fp_factor = 1 << frac_bits
seed = 123
image_to_view = 5 

def plot_snn_activity(input_spikes, neuron_layers, true_label, snn_prediction):
    output_neurons = neuron_layers[1]
    n_out = len(output_neurons)
    
    fig, (ax1, ax2, ax3) = plt.subplots(3, 1, figsize=(10, 12), gridspec_kw={'height_ratios': [1, 1, 0.6]})
    fig.suptitle(f"snn activity | true: {true_label} | prediction: {snn_prediction}", fontsize=14)

    # plot 1: input spike raster
    ax1.eventplot([np.where(s > 0)[0] for s in input_spikes], colors='black', linelengths=0.8)
    ax1.set_title("input spike train")
    ax1.set_ylabel("input neuron idx")
    ax1.set_xlim(0, timesteps)

    # plot 2: output membrane potentials
    ax2.set_title("output neuron membrane potential v(t)")
    for i, n in enumerate(output_neurons):
        color = 'red' if i == snn_prediction else ('green' if i == true_label else 'gray')
        lw = 2.0 if (i == snn_prediction or i == true_label) else 0.7
        ax2.plot(n.v_history, color=color, linewidth=lw, alpha=0.9)
    ax2.axhline(y=output_neurons[0].v_th, color='purple', linestyle='--', label='threshold')
    ax2.set_ylabel("potential (q-format)")
    ax2.set_xlim(0, timesteps)
    ax2.legend()

    # plot 3: output spike counts
    spike_counts = np.array([n.n_spikes for n in output_neurons])
    bar_colors = ['red' if i == snn_prediction else ('green' if i == true_label else 'gray') for i in range(n_out)]
    ax3.bar(np.arange(n_out), spike_counts, color=bar_colors)
    ax3.set_title("total output spike count (decision mechanism)")
    ax3.set_xlabel("class idx")
    ax3.set_ylabel("spike count")
    ax3.set_xticks(range(n_out))
    
    plt.tight_layout(rect=[0, 0.03, 1, 0.95])
    fname = f"snn_activity_true_{true_label}_pred_{snn_prediction}.png"
    plt.savefig(fname, dpi=120)
    print(f"saved visualization to {fname}")
    plt.close()

def main():
    (_, _), (x_test, y_test) = tf.keras.datasets.mnist.load_data()
    w1, b1, w2, b2, thresholds = load_quantized_params_from_mems(network_structure, bit_width)
    
    image_uint8 = x_test[image_to_view:image_to_view+1]
    pooled_uint8 = maxpool_images(image_uint8)
    prob_q = pixels_to_q_firing_probs(pooled_uint8, fp_factor).flatten()

    layer1 = [traceable_if_neuron(w1[i], b1[i], thresholds[0]) for i in range(network_structure[1])]
    layer2 = [traceable_if_neuron(w2[i], b2[i], thresholds[1]) for i in range(network_structure[2])]
    
    rng = np.random.default_rng(seed)
    input_spikes = generate_bernoulli_spikes(prob_q, timesteps, rng, fp_factor)
    for t in range(timesteps):
        l1_spikes = np.array([n.step(input_spikes[:, t]) for n in layer1])
        _ = [n.step(l1_spikes) for n in layer2]

    output_counts = np.array([n.n_spikes for n in layer2])
    prediction = np.argmax(output_counts)
    true_label = y_test[image_to_view]
    
    plot_snn_activity(input_spikes, [layer1, layer2], true_label, prediction)

if __name__ == "__main__":
    main()
