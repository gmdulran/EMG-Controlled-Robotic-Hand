function EMG_Hand_Control_Continuous()
%% --- Add BioRadio SDK path ---
sdkPath = 'C:\Users\gmdul\Downloads\360-0039BioRadioSDK\MATLAB';
if exist(sdkPath, 'dir')
    addpath(sdkPath);
else
    error('BioRadio SDK path not found: %s', sdkPath);
end

%% --- Load BioRadio API ---
apiPath = 'C:\Users\gmdul\Downloads\360-0039BioRadioSDK\API\BioRadioSDK.dll';
[deviceManager, flag] = load_API(apiPath);
if ~flag
    error('Could not load BioRadio API');
end

%% --- Find and connect to BioRadio ---
[deviceName, macID, ok] = BioRadio_Find(deviceManager);
if ~ok
    errordlg('Please select a BioRadio.');
    return
end

[myDevice, flag] = BioRadio_Connect(deviceManager, macID, deviceName);
if ~flag
    error('Connection to BioRadio failed');
end

%% Configuration for Robotic Hand
fingerPins = ["D2", "D3", "D4", "D5", "D6"];
wristPin = "D7";
startPos = [0, 0, 0, 60, 0];     % Open position
endPos = [60, 60, 60, 0, 60];     % Closed position
wristCenter = 0;
wristLeft = 35;
wristSpeedLimit = 3;              % Reduced for smoother wrist motion
fingerSpeedLimit = 25;            % Keep finger speed as before
currentPos = startPos;
currentWristPos = wristCenter;
fingerNames = {'Thumb', 'Index', 'Middle', 'Ring', 'Pinky'};

%% Clear any existing Arduino connection
fprintf('Clearing any existing Arduino connections...\n');
clear a servoObj wristServo

%% Initialize Arduino Connection
try
    fprintf('Connecting to Arduino...\n');
    a = arduino('COM12', 'Mega2560', 'ForceBuild', true);
    fprintf('Arduino connected successfully!\n');
    pause(2);
catch ME
    error('Failed to connect to Arduino. Error: %s\nMake sure:\n1. Arduino is connected\n2. COM port is correct\n3. No other programs are using the Arduino', ME.message);
end

%% Create servo objects
servoObj = cell(5, 1);
try
    fprintf('Initializing servos...\n');
    
    % Initialize wrist servo first
    fprintf('Initializing wrist servo on pin %s...\n', wristPin);
    wristServo = servo(a, wristPin);
    writePosition(wristServo, wristCenter/180);
    pause(0.5);
    
    % Initialize finger servos
    for i = 1:5
        fprintf('Initializing servo %d on pin %s...\n', i, fingerPins(i));
        servoObj{i} = servo(a, fingerPins(i));
        writePosition(servoObj{i}, startPos(i)/180);
        pause(0.3);
    end
    
    fprintf('All servos initialized successfully!\n');
catch ME  
     error('Failed to initialize servos. Error: %s\nCheck servo connections and power supply.', ME.message);
end

%% Main loop - keep running until user stops
keepRunning = true;
iteration = 1;

while keepRunning
    fprintf('\n=== Iteration %d ===\n', iteration);
    
    %% --- Stream EMG data for 6 seconds ---
    Fs = 250;
    duration = 6;
    fprintf('\n=== Collecting EMG data for %.1f seconds ===\n', duration);

    try
        BioRadioData = BioRadio_Stream(myDevice, duration, deviceName);
    catch ME
        error('Streaming failed: %s', ME.message);
    end

    %% --- Process EMG data ---
    temp = BioRadioData;
    while iscell(temp)
        temp = [temp{:}];
    end
    raw = double(temp);

    emg1 = raw(:,1);
    emg2 = raw(:,2);
    emg3 = raw(:,3);

    %% --- Filtering for all channels ---
    wo = 50/(Fs/2);
    bw = wo/35;
    [nb, na] = iirnotch(wo, bw);

    emgFiltered1 = filtfilt(nb, na, emg1)*1.2;
    emgFiltered2 = (filtfilt(nb, na, emg2))*1.2;
    emgFiltered3 = filtfilt(nb, na, emg3);

    %% --- Process each channel individually ---
    channels = {emgFiltered1, emgFiltered2, emgFiltered3};
    channelNames = {'Channel 1 (Fingers)', 'Channel 2 (Wrist)', 'Channel 3'};
    emgRect = cell(3,1);
    emgIntegrated = cell(3,1);
    emgIntegratedSmooth = cell(3,1);
    thresholds = zeros(3,1);
    emgDigital = cell(3,1);
    emgDigitalBlanking = cell(3,1);

    for ch = 1:3
        fprintf('\n--- Processing %s ---\n', channelNames{ch});
        
        dcOffset = sum(channels{ch}) / length(channels{ch});
        fprintf('DC Offset: %.6f mV\n', dcOffset);
        
        emgMeanRemoved = channels{ch} - dcOffset;
        emgRect{ch} = abs(emgMeanRemoved);
        
        windowSize = round(0.1 * Fs);
        fprintf('Integration window size: %d samples (%.2f ms)\n', windowSize, windowSize/Fs*1000);
        
        b = ones(1, windowSize) / windowSize;
        emgIntegrated{ch} = filtfilt(b, 1, emgRect{ch});
        
        smoothWindow = round(1 * Fs);
        smoothFilter = ones(1, smoothWindow) / smoothWindow;
        emgIntegratedSmooth{ch} = filtfilt(smoothFilter, 1, emgIntegrated{ch});
        fprintf('Smoothing window size: %d samples (%.2f ms)\n', smoothWindow, smoothWindow/Fs*1000);

        [maxEnergy, maxIndex] = max(emgIntegratedSmooth{ch});
        t1 = maxIndex / Fs;
        fprintf('Maximum energy point: %.2f seconds (sample %d)\n', t1, maxIndex);

        mu_integrated = customMean(emgIntegratedSmooth{ch});
        sigma_integrated = sqrt(sum((emgIntegratedSmooth{ch} - mu_integrated).^2) / (length(emgIntegratedSmooth{ch}) - 1));
        thresholds(ch) = (mu_integrated + 2*sigma_integrated)*0.8;

        emgDigital{ch} = emgIntegratedSmooth{ch} > thresholds(ch);

        
        blankingSamples = round(1.5 * Fs);
        emgDigitalBlanking{ch} = zeros(size(emgIntegratedSmooth{ch}));
        blankingCounter = 0;
        currentState = 0;
        
        for i = 1:length(emgIntegratedSmooth{ch})
            if blankingCounter > 0
                emgDigitalBlanking{ch}(i) = currentState;
                blankingCounter = blankingCounter - 1;
            else
                if emgIntegratedSmooth{ch}(i) > thresholds(ch)
                    currentState = 1;
                    emgDigitalBlanking{ch}(i) = 1;
                    blankingCounter = blankingSamples;
                else
                    currentState = 0;
                    emgDigitalBlanking{ch}(i) = 0;
                end
            end
        end
    end

    %% --- Time vector ---
    t = (0:length(emgRect{1})-1)/Fs;

    %% --- Plotting - Replace old figure with new data ---
    if ishandle(1)
        close(1); % Close previous figure if it exists
    end
    hFig = figure(1);
    set(hFig, 'Name', 'EMG Analysis Results - Latest Capture', 'NumberTitle', 'off', 'Position', [100, 100, 1400, 1200]);
    
    % Only plot channels 1 and 2 (remove channel 3)
    for ch = 1:2
        subplot(4,2,ch);
        plot(t, channels{ch}, 'b');
        title(sprintf('%s - Raw EMG', channelNames{ch}));
        xlabel('Time (s)'); ylabel('Amplitude (mV)');
        grid on;
        
        subplot(4,2,ch+2);
        plot(t, emgRect{ch}, 'b');
        title(sprintf('%s - Rectified', channelNames{ch}));
        xlabel('Time (s)'); ylabel('Amplitude (mV)');
        grid on;
        
        subplot(4,2,ch+4);
        plot(t, emgIntegratedSmooth{ch}, 'm', 'LineWidth', 1.5); hold on;
        yline(thresholds(ch), 'r--', 'LineWidth', 2, 'DisplayName', sprintf('Threshold: %.4f', thresholds(ch)));
        title(sprintf('%s - Integrated Energy', channelNames{ch}));
        xlabel('Time (s)'); ylabel('Energy');
        legend;
        grid on;
        
        subplot(4,2,ch+6);
        stairs(t, emgDigitalBlanking{ch}, 'b', 'LineWidth', 1.5);
        title(sprintf('%s - Detection', channelNames{ch}));
        xlabel('Time (s)'); ylabel('Digital State');
        ylim([-0.1 1.1]);
        grid on;
    end
    drawnow

    %% --- Replay the digital signal pattern with hand movement ---
    fprintf('\n=== Replaying EMG pattern with hand movement ===\n');

    fingerTransitions = find(diff([0; emgDigitalBlanking{1}]) ~= 0);
    fingerStates = emgDigitalBlanking{1};

    wristTransitions = find(diff([0; emgDigitalBlanking{2}]) ~= 0);
    wristStates = emgDigitalBlanking{2};

    fprintf('Finger state transitions at: %s seconds\n', mat2str(t(fingerTransitions)));
    fprintf('Wrist state transitions at: %s seconds\n', mat2str(t(wristTransitions)));

    allTransitions = unique([fingerTransitions; wristTransitions]);
    transitionTimes = t(allTransitions);

    transitionFingerStates = fingerStates(allTransitions);
    transitionWristStates = wristStates(allTransitions);

    fprintf('Found %d state transitions to process\n', length(transitionTimes));

    if fingerStates(1) == 1
        fprintf('Initial finger state: CLOSED\n');
        moveAllFingers(servoObj, currentPos, endPos, fingerSpeedLimit);
        currentPos = endPos;
    else
        fprintf('Initial finger state: OPEN\n');
        moveAllFingers(servoObj, currentPos, startPos, fingerSpeedLimit);
        currentPos = startPos;
    end

    if wristStates(1) == 1
        fprintf('Initial wrist state: LEFT\n');
        moveWristSmoothly(wristServo, currentWristPos, wristLeft, wristSpeedLimit);
        currentWristPos = wristLeft;
    else
        fprintf('Initial wrist state: CENTERED\n');
        moveWristSmoothly(wristServo, currentWristPos, wristCenter, wristSpeedLimit);
        currentWristPos = wristCenter;
    end

    for i = 1:length(transitionTimes)
        transitionTime = transitionTimes(i);
        
        newFingerState = transitionFingerStates(i);
        newWristState = transitionWristStates(i);
        
        if newFingerState ~= fingerStates(max(1, allTransitions(i)-1))
            if newFingerState == 1
                fprintf('Time %.2fs: Closing fingers...\n', transitionTime);
                moveAllFingers(servoObj, currentPos, endPos, fingerSpeedLimit);
                currentPos = endPos;
            else
                fprintf('Time %.2fs: Opening fingers...\n', transitionTime);
                moveAllFingers(servoObj, currentPos, startPos, fingerSpeedLimit);
                currentPos = startPos;
            end
        end
        
        if newWristState ~= wristStates(max(1, allTransitions(i)-1))
            if newWristState == 1
                fprintf('Time %.2fs: Moving wrist left...\n', transitionTime);
                moveWristSmoothly(wristServo, currentWristPos, wristLeft, wristSpeedLimit);
                currentWristPos = wristLeft;
            else
                fprintf('Time %.2fs: Centering wrist...\n', transitionTime);
                moveWristSmoothly(wristServo, currentWristPos, wristCenter, wristSpeedLimit);
                currentWristPos = wristCenter;
            end
        end
    end

    fprintf('\nPattern replay complete!\n');

    displayStatus(currentPos, currentWristPos, startPos, endPos, fingerNames, wristCenter);
    
    choice = questdlg('Would you like to run another iteration?', 'Continue?', 'Yes', 'No', 'Yes');
    if strcmp(choice, 'No')
        keepRunning = false;
    end
    
    iteration = iteration + 1;
end

%% Clean up only when user decides to stop
fprintf('\nMoving to safe position before disconnecting...\n');
moveAllFingers(servoObj, currentPos, startPos, fingerSpeedLimit);
moveWristSmoothly(wristServo, currentWristPos, wristCenter, wristSpeedLimit);
pause(1);

BioRadio_Disconnect(myDevice);
clear a servoObj wristServo;
fprintf('All connections closed safely.\n');


% Local functions without end statements
function result = customMean(data)
    result = sum(data) / length(data);

function moveWristSmoothly(wristServo, currentPos, targetPos, speedLimit)
    % Calculate the number of steps needed for smooth movement
    distance = abs(targetPos - currentPos);
    steps = max(5, ceil(distance / speedLimit)); % Minimum 5 steps for smoothness
    
    % Create a smooth acceleration/deceleration profile
    t = linspace(0, 1, steps);
    % Cubic easing function for smooth acceleration and deceleration
    accelerationProfile = t .^ 2 .* (3 - 2 * t);
    
    for step = 1:steps
        % Calculate intermediate position with smooth easing
        intermediatePos = currentPos + (targetPos - currentPos) * accelerationProfile(step);
        
        % Move to intermediate position
        writePosition(wristServo, intermediatePos/180);
        pause(0.02);  % Very short pause for smooth motion
    end
    pause(0.05);  % Brief pause after movement

function moveAllFingers(servoObj, currentPositions, targetPositions, speedLimit)
    % Move all fingers simultaneously (original implementation without smoothing)
    numFingers = length(servoObj);
    
    % Find the maximum travel distance and steps needed
    maxTravel = 0;
    for i = 1:numFingers
        travel = abs(targetPositions(i) - currentPositions(i));
        maxTravel = max(maxTravel, travel);
    end
    
    steps = ceil(maxTravel / speedLimit);
    
    if steps > 1
        % Pre-calculate all intermediate positions
        intermediatePositions = zeros(steps, numFingers);
        for step = 1:steps
            for i = 1:numFingers
                if step == steps
                    intermediatePositions(step, i) = targetPositions(i);
                else
                    intermediatePositions(step, i) = currentPositions(i) + ...
                        (targetPositions(i) - currentPositions(i)) * step / steps;
                end
            end
        end
        
        % Move through all steps
        for step = 1:steps
            % Move all fingers to their positions for this step
            for i = 1:numFingers
                writePosition(servoObj{i}, intermediatePositions(step, i)/180);
            end
            pause(0.02);
        end
    else
        % Direct movement for small distances
        for i = 1:numFingers
            writePosition(servoObj{i}, targetPositions(i)/180);
        end
    end
    pause(0.1);

function displayStatus(currentPos, currentWristPos, startPos, endPos, fingerNames, wristCenter)
    fprintf('\nCurrent finger status:\n');
    for i = 1:5
        if currentPos(i) == startPos(i)
            status = 'OPEN';
        elseif currentPos(i) == endPos(i)
            status = 'CLOSED';
        else
            status = 'PARTIAL';
        end
        fprintf('  %s: %s (Position: %d°)\n', fingerNames{i}, status, currentPos(i));
    end
    
    if currentWristPos == wristCenter
        wristStatus = 'CENTERED';
    else
        wristStatus = 'LEFT';
    end
    fprintf('  Wrist: %s (Position: %d°)\n', wristStatus, currentWristPos);
