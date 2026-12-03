%% PEW W152 - STEP 01B: DEMOGRAPHIC CODE AUDIT
% Purpose:
% Verify the actual numeric codes and observed frequencies
% of the 7 selected demographic/background variables.
% No recoding or statistical analysis is performed.

clear;
clc;

%% Paths
dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFile = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs', 'Step01B_Demographic_Code_Audit.csv');

%% Load original dataset
T = readtable(dataFile, 'VariableNamingRule', 'preserve');

fprintf('============================================================\n');
fprintf('PEW W152 - STEP 01B: DEMOGRAPHIC CODE AUDIT\n');
fprintf('============================================================\n');
fprintf('Rows      : %d\n', height(T));
fprintf('Variables : %d\n\n', width(T));

%% Selected demographic variables
demoVars = {
    'F_AGECAT'
    'F_GENDER'
    'F_EDUCCAT'
    'F_INC_TIER2'
    'F_RACETHNMOD'
    'F_IDEO'
    'F_PARTYSUM_FINAL'
    };

%% Storage for audit output
Variable = {};
Code = [];
Count = [];
PercentTotal = [];
MissingN = [];

%% Inspect each variable
for i = 1:numel(demoVars)

    varName = demoVars{i};

    fprintf('\n============================================================\n');
    fprintf('%s\n', varName);
    fprintf('============================================================\n');

    if ~ismember(varName, T.Properties.VariableNames)
        fprintf('ERROR: Variable not found.\n');
        continue;
    end

    x = T.(varName);

    if ~isnumeric(x)
        fprintf('MATLAB imported this variable as: %s\n', class(x));
        disp(unique(x));
        continue;
    end

    miss = sum(ismissing(x));
    observed = x(~ismissing(x));
    codes = unique(observed);

    fprintf('Total N       : %d\n', numel(x));
    fprintf('Missing N     : %d\n', miss);
    fprintf('Observed codes: ');
    fprintf('%g ', codes);
    fprintf('\n\n');

    fprintf('%-12s %-12s %-12s\n', 'Code', 'Count', '% Total');
    fprintf('----------------------------------------\n');

    for j = 1:numel(codes)

        c = codes(j);
        n = sum(observed == c);
        pct = 100 * n / height(T);

        fprintf('%-12g %-12d %-12.2f\n', c, n, pct);

        Variable{end+1,1} = varName;
        Code(end+1,1) = c;
        Count(end+1,1) = n;
        PercentTotal(end+1,1) = pct;
        MissingN(end+1,1) = miss;

    end
end

%% Create and save audit table
Audit = table(Variable, Code, Count, PercentTotal, MissingN);

writetable(Audit, outputFile);

fprintf('\n============================================================\n');
fprintf('STEP 01B COMPLETE\n');
fprintf('============================================================\n');
fprintf('Audit saved to:\n%s\n', outputFile);