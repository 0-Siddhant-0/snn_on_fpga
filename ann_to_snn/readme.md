Artificial Neural Network(ANN) -> Spiking Neural Network(SNN)

Implements conventional Artificial Neural Network (ANN) to a Spiking Neural Network (SNN) using rate coding and data-based normalization, directly inspired by the 2017 paper "Conversion of Continuous-Valued Deep Networks to Efficient Event-Driven Networks for Image Classification" by Rueckauer et al.

Conversion process is based on mapping the continuous activation values of a trained ANN to the discrete, temporal firing rates of an SNN

To achieve functional equivalence between the ANN and SNN, the ANN's parameters are scaled using a data-based normalization technique. 
This involves finding the maximum activation value, λ  , for each layer l by running a representative dataset through the trained ANN (normalization.py). The weights (w) and biases (b) are then scaled to preserve the activation dynamics (scaling.py)

Synaptic weights are normalized by the ratio of maximum activations between the pre-synaptic layer (l-1) and the post-synaptic layer (l):

w’l = w_l * (lambda_l / lambda(l-1))

Biases are scaled by the inverse of the layer's maximum activation, transforming them into a constant input current for the SNN neurons:

b’_l = b_l / lambda_l

The resulting SNN is a non-leaky Integrate-and-Fire (IF) neurons whose membrane potential v(t) integrates weighted input spikes s_i(t) and the scaled bias (snn_neurons.py, quantization.py)

Membrane Potential Update :

v(t) = v(t-1) + sum_over_i( w’_i * s_i(t) ) + b’

Spike Generation & Reset :

A neuron fires when v(t) >= v_th.
A soft-reset mechanism is used to preserve surplus potential:

v(t) ← v(t) – v_th

```

[ 28x28 MNIST Image ]
         |
         v
+-------------------+
| 4x4 Max-Pooling   |
+-------------------+
         |
         v
[ 49 Pixel Values ] -- (Pixel intensity proportional to firing probability)
         |
         v
+-------------------+
|    Rate Coding    | -- (Generates 49 parallel spike trains over T timesteps)
+-------------------+
         |
         |---- [Spike Train 1] --- | |.|.||..|
         |---- [Spike Train 2] --- .||..| |..|
         | ...
         `---- [Spike Train 49] -- |.||.||.|||
         |
         v (All-to-All Connection)
+------------------------------------------------+
|      Hidden Layer                              |
|                                                |
|  (IF)   (IF)   (IF) ... (IF)   (IF)            | -- 20 Integrate-and-Fire Neurons
|                                                |
+------------------------------------------------+
         |
         v (Outputs are 20 new spike trains)
         |
         v (All-to-All Connection)
+------------------------------------------------+
|      Output Layer                              |
|                                                |
|  (IF)   (IF)   (IF) ... (IF)   (IF)            | -- 10 Integrate-and-Fire Neurons
|                                                |
+------------------------------------------------+
         |
         v (Outputs are 10 final spike trains)
         |
+------------------------------------------------+
|          Readout: Spike Counting               |
| (Sum total spikes for each of the 10 outputs)  |
+------------------------------------------------+
         |
         v
[Count_0, Count_1, ..., Count_9]
         |
         v
+------------------------------------------------+
|             argmax(counts)                     |
+------------------------------------------------+
         |
         v
[ Predicted Digit ]

```
