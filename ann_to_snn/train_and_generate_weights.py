# train_and_generate_weights.py

import numpy as np
import tensorflow as tf
from MLP_model import create_mlp, train_mlp
from data_processing import maxpool_images
from normalization import find_max_activations
from scaling import scale_ann_parameters
from quantization import save_quantized_params_to_mems

network_structure = [49, 20, 10]
epochs = 30
bit_width = 16
frac_bits = 8
fp_factor = 1 << frac_bits
num_analysis_images = 500
seed = 42

def main():
    (x_train, y_train), (x_test, y_test) = tf.keras.datasets.mnist.load_data()

    x_train_pooled = maxpool_images(x_train).astype("float32") / 255.0
    x_test_pooled = maxpool_images(x_test).astype("float32") / 255.0
    mlp_model = create_mlp(network_structure)
    mlp_model = train_mlp(mlp_model, x_train_pooled, y_train, epochs)
    _, acc = mlp_model.evaluate(x_test_pooled, y_test, verbose=0)
    print(f"ann accuracy: {acc:.4f}")

    rng = np.random.default_rng(seed)
    analysis_indices = rng.choice(x_train_pooled.shape[0], num_analysis_images, replace=False)
    analysis_data = x_train_pooled[analysis_indices]
    max_activations = find_max_activations(mlp_model, network_structure, analysis_data)

    snn_weights, snn_biases, snn_thresholds = scale_ann_parameters(
        mlp_model, network_structure, max_activations
    )

    save_quantized_params_to_mems(
        snn_weights, snn_biases, snn_thresholds,
        network_structure, bit_width, fp_factor
    )
    print("generated .mem")

if __name__ == "__main__":
    main()

