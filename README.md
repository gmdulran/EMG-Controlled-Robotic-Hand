# EMG-Controlled Robotic Hand

A small project exploring how muscle activity can be used to control a robotic hand.

The idea is straightforward: read EMG signals from a BioRadio, process the signals in MATLAB, and use the detected muscle activity to move a set of servo motors connected to an Arduino Mega.

This repository contains the MATLAB control code, hardware notes, project documentation and supporting media. It is a working record of the implementation, not a claim that the system is a finished medical or assistive device.

**Project presentation:** [EMG-Controlled Prosthetic Arm — Google Sites](https://sites.google.com/d/1KehD2d_0ZLRlOyyvwOIJVQK07GjlZ9WT/p/1jYbVyUa1kTpXHwiVX_NGqU9tS3GTmOGi/edit?pli=1)

## What the current version does

- Connects to a BioRadio device and records three EMG channels.
- Filters the signals and removes their DC offsets.
- Rectifies the signals and calculates a moving energy estimate.
- Uses a threshold and a blanking interval to detect muscle-activity events.
- Uses Channel 1 to open or close the five fingers.
- Uses Channel 2 to move the wrist between its centre and left positions.
- Sends servo commands through an Arduino Mega 2560.
- Plots the captured signals and detected states so the processing can be inspected.

Channel 3 is acquired and processed, but it is not currently connected to a hand movement.

## A note about the control method

The current MATLAB program records a six-second EMG segment, processes that segment, and then replays the detected states as hand movements. It repeats this capture-and-replay cycle until the user stops it. So, despite the function name, this version is **not continuous real-time EMG control**. That is an important distinction when describing the project or comparing it with a future real-time implementation.

## Hardware used in the code

| Part | Role |
|---|---|
| BioRadio EMG system | Acquires muscle activity from three channels |
| Arduino Mega 2560 | Generates the servo control signals |
| Five servo motors | Operate the thumb and four fingers |
| One servo motor | Moves the wrist |
| Computer running MATLAB | Acquires, processes, plots and sends commands |

The code uses Arduino pins D2–D6 for the finger servos and D7 for the wrist servo. The Arduino connection is currently set to `COM12`; change this for your computer.

## Project team

The project was developed with the following team members:

- H.B.D. Sasanka
- B.M. Rathnayake
- G.D.N.S. Silva
- S.H. Senaratne
- D.K.H.D. Thilakasiri
- V.T.N.A. Amarathunga
- D.T.S. Senanayake

## Project media

The `media/` directory is intended for the project demonstration video, poster and other supporting photographs. See [media/README.md](media/README.md) for the media index. The poster describes the EMG concept, BioRadio acquisition, Arduino Mega processing/control and possible future applications. The demonstration and poster files still need to be committed as binary assets.

## Repository layout

```text
EMG-Controlled-Robotic-Hand/
├── README.md
├── LICENSE
├── .gitignore
├── src/
│   └── matlab/
│       └── EMG_Hand_Control_Continuous.m
├── hardware/
│   ├── components.md
│   └── wiring.md
├── docs/
│   ├── signal-processing.md
│   └── operation-and-limitations.md
└── media/
    ├── README.md
    ├── emg-controlled-prosthetic-arm-poster.pdf  (to be uploaded)
    └── emg-hand-demonstration.mp4                (to be uploaded)
```

## Getting started

### 1. Requirements

- MATLAB with the required BioRadio SDK files.
- The BioRadio MATLAB SDK and its matching API DLL.
- MATLAB Support Package for Arduino Hardware.
- Signal Processing Toolbox functions used by the script, including `iirnotch` and `filtfilt`.
- An Arduino Mega 2560 and compatible servo motors.
- A BioRadio device configured to provide at least three EMG channels.

Exact MATLAB release and SDK compatibility have not yet been documented. Check these against the versions installed in your lab.

### 2. Set the BioRadio SDK paths

Open `src/matlab/EMG_Hand_Control_Continuous.m` and update `sdkPath` and `apiPath` near the top. The supplied file contains paths from the original development computer, so they will not work unchanged on another machine.

### 3. Set the Arduino port

Find the Arduino's COM port in Windows Device Manager and update the `arduino(...)` line. The current value, `COM12`, is specific to the original setup.

### 4. Check the servo setup

Confirm each servo's pin assignment and mechanical range before running the program. Start with the hand unloaded and keep a way to remove servo power quickly. See [hardware/wiring.md](hardware/wiring.md).

### 5. Run the program

In MATLAB, add `src/matlab` to the path and run:

```matlab
EMG_Hand_Control_Continuous
```

The program will ask you to select/connect to a BioRadio and then begin its capture-and-replay loop.

## Signal-processing outline

The processing in the supplied code is described in [docs/signal-processing.md](docs/signal-processing.md). In short, it applies a 50 Hz notch filter, removes the mean, rectifies the signal, smooths an energy estimate, and applies an adaptive threshold with a 1.5-second blanking interval.

## Current limitations and next steps

- The program uses a six-second capture followed by playback, rather than acting on each incoming sample in real time.
- The BioRadio SDK paths and Arduino COM port are hard-coded and need to be made configurable.
- Channel 3 is not assigned to a movement.
- The threshold is calculated from each captured segment; calibration across users and sessions has not been evaluated here.
- Servo angles and finger positions depend on the mechanical build and need to be checked carefully.
- The supplied MATLAB file has not been independently tested on another computer or MATLAB release.

A sensible next step is to separate acquisition, signal processing and motor control into smaller functions, then test each part before attempting real-time operation.

## Safety

This is an experimental student engineering project. It is not a certified prosthesis or medical device. Keep fingers clear of linkages, use an appropriately rated external servo supply, connect the supply ground to Arduino ground, and provide a quick way to disconnect servo power. Do not connect servo power to the Arduino 5 V pin unless the supply and board are specifically rated for the total load.

## Contributing

If you try the code on a different setup, documenting the MATLAB release, BioRadio SDK version, Arduino port and any changes you made will make the project easier for the next person to reproduce.

## License

The project files are provided under the MIT License. See [LICENSE](LICENSE).
