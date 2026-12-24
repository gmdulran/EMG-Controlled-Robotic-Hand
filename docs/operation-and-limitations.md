# Operation, testing notes and limitations

## Normal run sequence

1. MATLAB loads the BioRadio SDK and API.
2. The user selects and connects to a BioRadio.
3. MATLAB connects to an Arduino Mega 2560 on the configured COM port.
4. Six servo objects are initialized and moved to the configured starting positions.
5. The program records a six-second, three-channel EMG segment.
6. MATLAB filters and processes the segment, then plots the raw, rectified, smoothed and detected signals for Channels 1 and 2.
7. The detected finger and wrist states are replayed as servo movements.
8. The user can choose whether to capture another segment.
9. On normal exit, the code returns the hand and wrist to their starting positions and disconnects the BioRadio.

## Things to verify before a lab demonstration

- Confirm the BioRadio is returning at least three columns of data in the expected order.
- Confirm the sampling rate really is 250 Hz for the selected BioRadio configuration.
- Confirm the installed MATLAB toolboxes provide the functions used by the program.
- Confirm the Arduino COM port and board type.
- Test each servo separately and verify that the programmed angles do not bind the mechanism.
- Check that the EMG threshold separates relaxed and active muscle conditions for the actual electrode placement.

## Known limitations from the current implementation

- It records a complete six-second segment before commanding the hand, so movement does not follow the muscle signal live.
- Channel 3 is not mapped to an actuator.
- SDK paths and the COM port are fixed in the source file.
- Thresholds are recalculated from each segment; repeatability across sessions has not been established.
- The code's cleanup sequence is reached on the normal user-selected exit path. An unexpected runtime error may bypass that sequence, so a physical servo-power disconnect remains important.
- The code has not been validated as a medical or assistive device.

## Suggested development work

1. Move SDK paths, COM port and sampling settings into a configuration section.
2. Add explicit error-safe cleanup for the BioRadio, Arduino and servo outputs.
3. Test the signal-processing stages using saved EMG recordings before connecting the hand.
4. Record calibration data and evaluate false detections and missed detections.
5. Refactor acquisition, processing and actuator control into separate functions.
6. Only then investigate a genuinely streaming, low-latency implementation.
