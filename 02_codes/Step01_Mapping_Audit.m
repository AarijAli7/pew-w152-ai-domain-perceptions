%% PEW W152 - STEP 01: MAPPING AUDIT
% Purpose:
% Verify selected variables in the original dataset and inspect their
% observed values/codes before any recoding or statistical analysis.

clear;
clc;

%% -------------------------------------------------------------
% 1. FILE PATHS
% --------------------------------------------------------------

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

fprintf('============================================================\n');
fprintf('PEW W152 - STEP 01: MAPPING AUDIT\n');
fprintf('============================================================\n\n');

%% -------------------------------------------------------------
% 2. LOAD ORIGINAL DATA
% --------------------------------------------------------------

T = readtable(dataFile, 'VariableNamingRule', 'preserve');

fprintf('Dataset loaded successfully.\n');
fprintf('Rows       : %d\n', height(T));
fprintf('Variables  : %d\n\n', width(T));

%% -------------------------------------------------------------
% 3. SELECTED VARIABLES
% --------------------------------------------------------------

% Identification / survey design
designVars = {
    'QKEY'
    'FORM_W152'
    'WEIGHT_W152'
    };

% General AI input variables
aiInputVars = {
    'AI_HEARD_W152'
    'CNCEXC_W152'
    'USEAI_W152'
    'AICONTROL1_W152'
    };

% Demographic/background variables
demoVars = {
    'F_AGECAT'
    'F_GENDER'
    'F_EDUCCAT'
    'F_INC_TIER2'
    'F_RACETHNMOD'
    'F_IDEO'
    'F_PARTYSUM_FINAL'
    };

% Health / Medicine outcomes
healthVars = {
    'HUMANVAI_a_W152'
    'AIFUTRIMPCT_a_W152'
    'AIJOBIMPCT_e_W152'
    };

% News / Journalism outcomes
newsVars = {
    'HUMANVAI_b_W152'
    'AIFUTRIMPCT_j_W152'
    'AIJOBIMPCT_g_W152'
    };

% Arts / Creative outcomes
artsVars = {
    'HUMANVAI_d_W152'
    'AIFUTRIMPCT_f_W152'
    'AIJOBIMPCT_i_W152'
    };

analysisVars = [
    aiInputVars
    demoVars
    healthVars
    newsVars
    artsVars
    ];

allAuditVars = [
    designVars
    analysisVars
    ];

%% -------------------------------------------------------------
% 4. CHECK WHETHER ALL VARIABLES EXIST
% --------------------------------------------------------------

datasetVars = T.Properties.VariableNames;

fprintf('VARIABLE EXISTENCE CHECK\n');
fprintf('------------------------------------------------------------\n');

existStatus = false(numel(allAuditVars),1);

for i = 1:numel(allAuditVars)

    existStatus(i) = ismember(allAuditVars{i}, datasetVars);

    if existStatus(i)
        fprintf('[FOUND]   %s\n', allAuditVars{i});
    else
        fprintf('[MISSING] %s\n', allAuditVars{i});
    end

end

fprintf('\n');

if all(existStatus)
    fprintf('RESULT: All selected variables are present in the dataset.\n\n');
else
    fprintf('WARNING: One or more selected variables are missing.\n');
    fprintf('Do not continue until resolved.\n\n');
end

%% -------------------------------------------------------------
% 5. INSPECT OBSERVED VALUES FOR EACH VARIABLE
% --------------------------------------------------------------

fprintf('OBSERVED VALUE / CODE AUDIT\n');
fprintf('============================================================\n');

auditResults = table();

for i = 1:numel(allAuditVars)

    varName = allAuditVars{i};

    fprintf('\n------------------------------------------------------------\n');
    fprintf('%s\n', varName);
    fprintf('------------------------------------------------------------\n');

    if ~ismember(varName, datasetVars)
        fprintf('VARIABLE NOT FOUND\n');
        continue;
    end

    x = T.(varName);

    % For numeric variables
    if isnumeric(x)

        missingN = sum(ismissing(x));
        validX = x(~ismissing(x));

        fprintf('MATLAB type : numeric\n');
        fprintf('Missing     : %d\n', missingN);

        if ~isempty(validX)

            values = unique(validX);

            fprintf('Observed values:\n');

            for j = 1:numel(values)
                n = sum(validX == values(j));
                fprintf('  %g : %d\n', values(j), n);
            end

        end

    % For categorical/string/cell variables
    else

        missingN = sum(ismissing(x));

        fprintf('MATLAB type : %s\n', class(x));
        fprintf('Missing     : %d\n', missingN);

        disp(groupsummary(table(x), 'x'));

    end

end

%% -------------------------------------------------------------
% 6. FORM-SPECIFIC AUDIT OF THE 9 OUTCOMES
% --------------------------------------------------------------

fprintf('\n============================================================\n');
fprintf('FORM-SPECIFIC OUTCOME AUDIT\n');
fprintf('============================================================\n\n');

outcomeVars = [
    healthVars
    newsVars
    artsVars
    ];

forms = unique(T.FORM_W152(~ismissing(T.FORM_W152)));

for i = 1:numel(outcomeVars)

    varName = outcomeVars{i};

    fprintf('------------------------------------------------------------\n');
    fprintf('%s\n', varName);

    x = T.(varName);

    for f = 1:numel(forms)

        idx = T.FORM_W152 == forms(f);

        nTotal = sum(idx);
        nObserved = sum(~ismissing(x(idx)));

        fprintf('Form %g: total = %d | nonmissing = %d | missing = %d\n', ...
            forms(f), ...
            nTotal, ...
            nObserved, ...
            nTotal - nObserved);

    end

end

%% -------------------------------------------------------------
% 7. SAVE VARIABLE EXISTENCE AUDIT
% --------------------------------------------------------------

Variable = allAuditVars;
FoundInDataset = existStatus;

existenceTable = table(Variable, FoundInDataset);

outFile = fullfile(outputFolder, ...
    'Step01_Selected_Variable_Existence_Audit.csv');

writetable(existenceTable, outFile);

fprintf('\n============================================================\n');
fprintf('STEP 01 COMPLETE\n');
fprintf('============================================================\n');
fprintf('Existence audit saved to:\n%s\n', outFile);