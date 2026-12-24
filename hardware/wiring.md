# Wiring notes

The MATLAB code assigns the servo signal connections as follows:

| Arduino Mega pin | Connected servo |
|---|---|
| D2 | Thumb |
| D3 | Index finger |
| D4 | Middle finger |
| D5 | Ring finger |
| D6 | Pinky |
| D7 | Wrist |

The BioRadio communicates with MATLAB through its own SDK. The source code does not describe the electrode placement or the BioRadio's physical connection details, so those should be taken from the device's lab documentation rather than guessed here.

## Power and grounding

- Use a regulated external supply suitable for the combined servo current, including startup and stall current.
- Connect the external supply ground and Arduino ground together so the servo signal has a common reference.
- Do not assume the Arduino board's 5 V rail can power all six servos.
- Check servo polarity and signal wiring before switching on.
- Keep the mechanism unloaded during the first movement test and have a quick way to remove servo power.

The exact servo power wiring and supply rating depend on the selected servo models and are not specified in the original code.
