%% PEW W152 - STEP 02A
% HEALTH / MEDICINE DESCRIPTIVE ANALYSIS
%
% Outcomes:
% 1. HUMANVAI_a_W152      - AI vs humans: medical diagnosis
% 2. AIFUTRIMPCT_a_W152   - Future impact on medical care
% 3. AIJOBIMPCT_e_W152    - Employment impact on medical doctors
%
% Outputs:
% Unweighted counts + survey-weighted percentages
%
% No recoding.
% No inferential testing.
% No regression.

clear;
clc;

%% -------------------------------------------------------------
% PATHS
% --------------------------------------------------------------

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

%% -------------------------------------------------------------
% LOAD DATA
% --------------------------------------------------------------

T = readtable(dataFile, 'VariableNamingRule', 'preserve');

fprintf('============================================================\n');
fprintf('STEP 02A - HEALTH / MEDICINE DESCRIPTIVES\n');
fprintf('============================================================\n');
fprintf('Dataset rows: %d\n\n', height(T));

w = T.WEIGHT_W152;

%% =============================================================
% OUTCOME 1
% HUMAN-AI CAPABILITY: MEDICAL DIAGNOSIS
% =============================================================

varName = 'HUMANVAI_a_W152';

codes = [1 2 3 4 99];

labels = {
    'AI would do this better'
    'AI would do this worse'
    'AI would do this about the same'
    'Not sure'
    'Refused / Web blank'
    };

Health_Capability = makeWeightedTable( ...
    T.(varName), w, codes, labels, varName);

fprintf('\nHEALTH OUTCOME 1: MEDICAL DIAGNOSIS\n');
disp(Health_Capability);

writetable(Health_Capability, ...
    fullfile(outputFolder, ...
    'Step02A_Health_01_Medical_Diagnosis.csv'));

%% =============================================================
% OUTCOME 2
% FUTURE IMPACT: MEDICAL CARE
% =============================================================

varName = 'AIFUTRIMPCT_a_W152';

codes = [1 2 3 4 5 6 99];

labels = {
    'Very positive'
    'Somewhat positive'
    'Equally positive and negative'
    'Somewhat negative'
    'Very negative'
    'Not sure'
    'Refused / Web blank'
    };

Health_Future = makeWeightedTable( ...
    T.(varName), w, codes, labels, varName);

fprintf('\nHEALTH OUTCOME 2: FUTURE IMPACT ON MEDICAL CARE\n');
disp(Health_Future);

writetable(Health_Future, ...
    fullfile(outputFolder, ...
    'Step02A_Health_02_Medical_Care_Future_Impact.csv'));

%% =============================================================
% OUTCOME 3
% EMPLOYMENT IMPACT: MEDICAL DOCTORS
% =============================================================

varName = 'AIJOBIMPCT_e_W152';

codes = [1 2 3 4 99];

labels = {
    'More jobs'
    'Fewer jobs'
    'Will not make much difference'
    'Not sure'
    'Refused / Web blank'
    };

Health_Jobs = makeWeightedTable( ...
    T.(varName), w, codes, labels, varName);

fprintf('\nHEALTH OUTCOME 3: JOBS FOR MEDICAL DOCTORS\n');
disp(Health_Jobs);

writetable(Health_Jobs, ...
    fullfile(outputFolder, ...
    'Step02A_Health_03_Medical_Doctors_Jobs.csv'));

%% -------------------------------------------------------------
% FINISH
% -------------------------------------------------------------

fprintf('\n============================================================\n');
fprintf('STEP 02A COMPLETE\n');
fprintf('Three Health / Medicine descriptive tables saved in:\n');
fprintf('%s\n', outputFolder);
fprintf('============================================================\n');

%% =============================================================
% LOCAL FUNCTION
% =============================================================

function Result = makeWeightedTable(x, w, codes, labels, variableName)

    % Identify respondents who actually received / answered variable
    observed = ~ismissing(x);

    xObs = x(observed);
    wObs = w(observed);

    totalUnweighted = numel(xObs);
    totalWeight = sum(wObs);

    nCodes = numel(codes);

    Count = zeros(nCodes,1);
    WeightedPercent = zeros(nCodes,1);

    for k = 1:nCodes

        idx = xObs == codes(k);

        Count(k) = sum(idx);

        if totalWeight > 0
            WeightedPercent(k) = ...
                100 * sum(wObs(idx)) / totalWeight;
        else
            WeightedPercent(k) = NaN;
        end
    end

    Variable = repmat({variableName}, nCodes, 1);
    Code = codes(:);
    Response = labels(:);

    Result = table( ...
        Variable, ...
        Code, ...
        Response, ...
        Count, ...
        WeightedPercent);

    fprintf('Observed unweighted N = %d\n', totalUnweighted);
    fprintf('Weighted denominator  = %.4f\n', totalWeight);

end