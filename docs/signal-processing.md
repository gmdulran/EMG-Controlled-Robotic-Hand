# EMG signal processing in the current code

This document follows the operations in `EMG_Hand_Control_Continuous.m`.

## 1. Acquisition

The program requests three channels from the BioRadio and records a segment lasting six seconds. The sampling frequency used for the processing calculations is set to 250 Hz.

## 2. 50 Hz notch filtering

A 50 Hz IIR notch filter is designed using `iirnotch` and applied with `filtfilt`. This is intended to reduce mains-frequency interference. Channels 1 and 2 are multiplied by 1.2 after filtering; Channel 3 is not.

## 3. Mean removal and rectification

For each channel, the mean is subtracted to remove the DC component. The absolute value is then taken:

\[
x_r[n] = |x_f[n] - \bar{x}_f|.
\]

## 4. Integrated and smoothed activity

The rectified signal is passed through a 100 ms moving-average filter. A further one-second moving-average filter smooths the resulting activity estimate. Both stages use `filtfilt` in the supplied code.

## 5. Threshold and event blanking

For each processed channel, the threshold is calculated as

\[
T = 0.8(\mu + 2\sigma),
\]

where \(\mu\) and \(\sigma\) are the mean and sample standard deviation of the smoothed activity in that captured segment. A sample above the threshold sets the digital state to one. After a detection, the code holds the state for a 1.5-second blanking interval before checking for another event.

## 6. Movement mapping

- Channel 1 detection: closes the fingers; the inactive state opens them.
- Channel 2 detection: moves the wrist left; the inactive state returns it to centre.
- Channel 3: processed, but not used to command a movement.

## Important implementation detail

Because `filtfilt` processes a complete segment in forward and reverse directions, and because the code waits for a six-second recording before processing, this implementation is segment-based. It should not be described as sample-by-sample real-time control.
