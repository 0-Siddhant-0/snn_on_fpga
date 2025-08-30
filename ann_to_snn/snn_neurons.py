# snn_neurons.py

import numpy as np

class if_neuron:
    # fixed-point integer-only integrate-and-fire (if) neuron
    def __init__(self, weights_q, bias_q, v_th_q):
        self.weights = np.asarray(weights_q, dtype=np.int32)
        self.bias = np.int32(bias_q)
        self.v_th = np.int32(v_th_q)
        self.v = np.int64(0) 
        self.n_spikes = 0

    def reset(self):
        # hard-reset for new sample
        self.v = np.int64(0)
        self.n_spikes = 0

    def step(self, input_spikes_t):
        # current(t) = w • s_in(t) + b; v(t) = v(t-1) + current(t).
        current = np.dot(self.weights, input_spikes_t)
        self.v += np.int64(current) + np.int64(self.bias)

        if self.v >= self.v_th:
            self.n_spikes += 1
            # if v(t) >= v_th, then v(t) := v(t) - v_th.
            # reset by subtraction 
            self.v -= self.v_th
            return 1
        return 0

class traceable_if_neuron(if_neuron):
    # for visualization 
    def __init__(self, weights_q, bias_q, v_th_q):
        super().__init__(weights_q, bias_q, v_th_q)
        self.v_history = []
        self.spike_history = []

    def reset(self):
        super().reset()
        self.v_history = []
        self.spike_history = []

    def step(self, input_spikes_t):
        spike = super().step(input_spikes_t)
        self.v_history.append(self.v)
        self.spike_history.append(spike)
        return spike
