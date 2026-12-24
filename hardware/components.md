# Hardware and components

This list reflects the components and interfaces visible in the MATLAB program. It is not a complete purchasing list; exact servo models, mechanical parts and power-supply ratings were not specified in the source code.

| Component | Quantity | Purpose / notes |
|---|---:|---|
| BioRadio EMG system | 1 | Supplies the three recorded EMG channels |
| Arduino Mega 2560 | 1 | Receives commands from MATLAB and drives servo signal pins |
| Finger servos | 5 | Thumb, index, middle, ring and pinky |
| Wrist servo | 1 | Wrist movement |
| Computer with MATLAB | 1 | BioRadio acquisition, signal processing, plotting and Arduino communication |

## Servo positions in the supplied code

- Finger pins: D2, D3, D4, D5 and D6.
- Wrist pin: D7.
- Finger open position vector: `[0, 0, 0, 60, 0]` degrees.
- Finger closed position vector: `[60, 60, 60, 0, 60]` degrees.
- Wrist centre: `0` degrees.
- Wrist left: `35` degrees.

These are command positions in the code, not verified safe limits for every servo or hand mechanism. Check the actual hardware before use.
