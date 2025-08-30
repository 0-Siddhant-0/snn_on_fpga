# MLP_model.py

from tensorflow import keras

def create_mlp(structure):
    model = keras.Sequential([
        keras.layers.Dense(structure[1], input_shape=(structure[0],), activation='relu', name='hidden'),
        keras.layers.Dense(structure[2], activation='softmax', name='output')
    ])
    model.compile(optimizer='adam', loss='sparse_categorical_crossentropy', metrics=['accuracy'])
    return model

def train_mlp(model, x_train, y_train, epochs):
    model.fit(x_train, y_train, epochs=epochs, verbose=0)
    return model

