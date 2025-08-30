# data_processing.py

import numpy as np

def maxpool_images(images_uint8):
    # reduces mnist (n,28,28) -> (n,7,7) using 4x4 max-pooling.
    n = images_uint8.shape[0]
    reshaped = images_uint8.reshape(n, 7, 4, 7, 4)
    pooled = reshaped.max(axis=(2, 4))
    return pooled.reshape(n, -1) # flatten to (n, 49)

def pixels_to_q_firing_probs(pixels_uint8, fp_factor):
    # converts pixel intensity (0..255) to a fixed-point probability (0..fp_factor).
    # p_q = round(pixel_value * fp_factor / 255)
    return ((pixels_uint8.astype(np.int32) * fp_factor) + 127) // 255

def generate_bernoulli_spikes(prob_q_vec, timesteps, rng, fp_factor):
    # rate coding!
    # spike train using bernoulli trials for each timestep.
    # spike(t) = 1 if uniform_random(0, fp_factor-1) < prob_q, else 0.
    inputs = prob_q_vec.shape[0]
    random_values = rng.integers(low=0, high=fp_factor, size=(inputs, timesteps), dtype=np.int32)
    spikes = (random_values < prob_q_vec[:, None]).astype(np.int32)
    return spikes

