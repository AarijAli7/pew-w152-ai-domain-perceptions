%% PEW W152 - STEP 02F
% BOOTSTRAP 95% CONFIDENCE INTERVALS
% FOR THE 9 DESCRIPTIVE OUTCOME VARIABLES
%
% Method:
% Respondent-level nonparametric bootstrap
% Sampling with replacement
% Survey weight WEIGHT_W152 retained with each respondent
% 2,000 bootstrap replicates
%
% IMPORTANT:
% This step does NOT recode or collapse responses.
% Not sure and Refused/Web blank remain included so that
% the confidence intervals correspond exactly to the
% original descriptive weighted percentages.

clear;
clc;

%% -------------------------------------------------------------
% PATHS
% -------------------------------------------------------------

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

outFile = fullfile(outputFolder, ...
    'Step02F_Descriptive_Bootstrap_95CI_All_Outcomes.csv');

%% -------------------------------------------------------------
% SETTINGS
% -------------------------------------------------------------

B = 2000;            % Number of bootstrap replicates
rng(152,'twister');  % Fixed seed for reproducibility

%% -------------------------------------------------------------
% LOAD DATA
% -------------------------------------------------------------

T = readtable(dataFile, 'VariableNamingRule', 'preserve');

w = T.WEIGHT_W152;

fprintf('============================================================\n');
fprintf('STEP 02F - DESCRIPTIVE BOOTSTRAP 95%% CIs\n');
fprintf('============================================================\n');
fprintf('Dataset N             : %d\n',height(T));
fprintf('Bootstrap replicates  : %d\n\n',B);

%% -------------------------------------------------------------
% DEFINE THE 9 OUTCOME VARIABLES
% -------------------------------------------------------------

Domain = {
    'Health / Medicine'
    'Health / Medicine'
    'Health / Medicine'
    'News / Journalism'
    'News / Journalism'
    'News / Journalism'
    'Arts / Creative'
    'Arts / Creative'
    'Arts / Creative'
    };

Outcome = {
    'Human-AI capability - Medical diagnosis'
    'Future impact - Medical care'
    'Employment impact - Medical doctors'
    'Human-AI capability - News story writing'
    'Future impact - News people get'
    'Employment impact - Journalists'
    'Human-AI capability - Song writing'
    'Future impact - Arts and entertainment'
    'Employment impact - Musicians'
    };

Variable = {
    'HUMANVAI_a_W152'
    'AIFUTRIMPCT_a_W152'
    'AIJOBIMPCT_e_W152'
    'HUMANVAI_b_W152'
    'AIFUTRIMPCT_j_W152'
    'AIJOBIMPCT_g_W152'
    'HUMANVAI_d_W152'
    'AIFUTRIMPCT_f_W152'
    'AIJOBIMPCT_i_W152'
    };

%% -------------------------------------------------------------
% STORAGE FOR FINAL RESULTS
% -------------------------------------------------------------

ResultDomain = {};
ResultOutcome = {};
ResultVariable = {};
ResultResponse = {};

ResultCode = [];
ResultCount = [];
ResultWeightedPercent = [];
ResultCI_Lower = [];
ResultCI_Upper = [];
ResultApplicableN = [];
ResultB = [];

%% =============================================================
% LOOP THROUGH ALL 9 OUTCOMES
% =============================================================

for v = 1:numel(Variable)

    varName = Variable{v};

    fprintf('\n============================================================\n');
    fprintf('%s\n',Domain{v});
    fprintf('%s\n',Outcome{v});
    fprintf('Variable: %s\n',varName);
    fprintf('============================================================\n');

    x = T.(varName);

    %% ---------------------------------------------------------
    % DEFINE OFFICIAL RESPONSE CODES/LABELS
    % ----------------------------------------------------------

    if startsWith(varName,'HUMANVAI')

        codes = [1 2 3 4 99];

        labels = {
            'AI would do this better'
            'AI would do this worse'
            'AI would do this about the same'
            'Not sure'
            'Refused / Web blank'
            };

    elseif startsWith(varName,'AIFUTRIMPCT')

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

    elseif startsWith(varName,'AIJOBIMPCT')

        codes = [1 2 3 4 99];

        labels = {
            'More jobs'
            'Fewer jobs'
            'Will not make much difference'
            'Not sure'
            'Refused / Web blank'
            };

    end

    %% ---------------------------------------------------------
    % KEEP ONLY RESPONDENTS TO WHOM THE ITEM APPLIED
    %
    % Structural split-form missingness is therefore excluded.
    % ----------------------------------------------------------

    applicable = ~ismissing(x) & ~ismissing(w);

    xA = x(applicable);
    wA = w(applicable);

    nA = numel(xA);

    fprintf('Applicable respondent N: %d\n',nA);

    %% ---------------------------------------------------------
    % ORIGINAL WEIGHTED ESTIMATES
    % ----------------------------------------------------------

    totalWeight = sum(wA);

    K = numel(codes);

    pointEstimate = zeros(K,1);
    countOriginal = zeros(K,1);

    for k = 1:K

        idx = xA == codes(k);

        countOriginal(k) = sum(idx);

        pointEstimate(k) = ...
            100 * sum(wA(idx)) / totalWeight;

    end

    %% ---------------------------------------------------------
    % BOOTSTRAP STORAGE
    % Rows = bootstrap replicates
    % Columns = response categories
    % ----------------------------------------------------------

    bootPct = NaN(B,K);

    %% ---------------------------------------------------------
    % RESPONDENT-LEVEL BOOTSTRAP
    % ----------------------------------------------------------

    fprintf('Running %d bootstrap replicates...\n',B);

    for b = 1:B

        % Draw nA respondents WITH replacement
        draw = randi(nA,nA,1);

        xb = xA(draw);
        wb = wA(draw);

        denominator = sum(wb);

        for k = 1:K

            idx = xb == codes(k);

            bootPct(b,k) = ...
                100 * sum(wb(idx)) / denominator;

        end

        % Progress display
        if mod(b,500) == 0
            fprintf('  Completed %d / %d\n',b,B);
        end

    end

    %% ---------------------------------------------------------
    % PERCENTILE 95% CONFIDENCE INTERVALS
    % ----------------------------------------------------------

    ciLower = prctile(bootPct,2.5,1);
    ciUpper = prctile(bootPct,97.5,1);

    %% ---------------------------------------------------------
    % DISPLAY RESULTS
    % ----------------------------------------------------------

    fprintf('\n%-32s %8s %12s %12s\n', ...
        'Response','Weighted %','95% CI Low','95% CI High');

    fprintf('-----------------------------------------------------------------\n');

    for k = 1:K

        fprintf('%-32s %8.2f %12.2f %12.2f\n', ...
            labels{k}, ...
            pointEstimate(k), ...
            ciLower(k), ...
            ciUpper(k));

        %% Save row
        ResultDomain{end+1,1} = Domain{v};
        ResultOutcome{end+1,1} = Outcome{v};
        ResultVariable{end+1,1} = varName;
        ResultResponse{end+1,1} = labels{k};

        ResultCode(end+1,1) = codes(k);
        ResultCount(end+1,1) = countOriginal(k);
        ResultWeightedPercent(end+1,1) = pointEstimate(k);
        ResultCI_Lower(end+1,1) = ciLower(k);
        ResultCI_Upper(end+1,1) = ciUpper(k);
        ResultApplicableN(end+1,1) = nA;
        ResultB(end+1,1) = B;

    end

end

%% -------------------------------------------------------------
% BUILD FINAL TABLE
% -------------------------------------------------------------

BootstrapResults = table( ...
    ResultDomain, ...
    ResultOutcome, ...
    ResultVariable, ...
    ResultResponse, ...
    ResultCode, ...
    ResultCount, ...
    ResultWeightedPercent, ...
    ResultCI_Lower, ...
    ResultCI_Upper, ...
    ResultApplicableN, ...
    ResultB);

BootstrapResults.Properties.VariableNames = {
    'Domain'
    'Outcome'
    'Variable'
    'Response'
    'Code'
    'Unweighted_n'
    'Weighted_Percent'
    'CI95_Lower'
    'CI95_Upper'
    'Applicable_N'
    'Bootstrap_Replicates'
    };

%% -------------------------------------------------------------
% ROUND FOR OUTPUT
% -------------------------------------------------------------

BootstrapResults.Weighted_Percent = ...
    round(BootstrapResults.Weighted_Percent,2);

BootstrapResults.CI95_Lower = ...
    round(BootstrapResults.CI95_Lower,2);

BootstrapResults.CI95_Upper = ...
    round(BootstrapResults.CI95_Upper,2);

%% -------------------------------------------------------------
% SAVE
% -------------------------------------------------------------

writetable(BootstrapResults,outFile);

fprintf('\n============================================================\n');
fprintf('STEP 02F COMPLETE\n');
fprintf('============================================================\n');
fprintf('All 9 outcome bootstrap CIs saved to:\n');
fprintf('%s\n',outFile);