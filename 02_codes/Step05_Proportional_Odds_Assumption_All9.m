%% PEW W152 - STEP 05
% PROPORTIONAL-ODDS / PARALLEL-SLOPES ASSUMPTION TEST
% FOR ALL 9 ORDINAL LOGISTIC REGRESSION MODELS (Step04 specification)
%
% Compares, for each of the 9 outcomes:
%   1. Proportional-odds model      (IncludeClassInteractions = false)
%   2. Non-parallel ordinal model   (IncludeClassInteractions = true)
%
% Test: deviance-difference (likelihood-ratio) chi-square
%   H0: proportional-odds assumption holds
%   p >= .05 -> no evidence of violation
%   p <  .05 -> evidence of violation
%
% Sample and design matrix are identical to Step04_All_9_Ordinal_Regressions.m
% (same outcome coding, same 11 covariates, same 30-column design,
% same complete-case rule, WEIGHT_W152 as weights).
%
% Revision (30 Nov 2026): logic of the original Step05 is unchanged. Added:
%   - each model fitted inside try/catch, so one failed fit does not stop
%     the run; the error message is recorded in the output
%   - convergence warnings captured per model
%   - results written to CSV after every model (partial results kept)
%   - parameter counts taken from the coefficient table
%   - optional switch excludeOtherGender (default false = Step04 sample)
%
% Note: weights are survey weights, so the deviance difference is a
% weighted pseudo-likelihood comparison, as in the original Step05.
%
% Output: 03_outputs\Step05_Proportional_Odds_Assumption_All9.csv

clear;
clc;

%% =============================================================
% PATHS
% =============================================================

dataFile = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');

outputFolder = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

outFile = fullfile(outputFolder, ...
    'Step05_Proportional_Odds_Assumption_All9.csv');

%% =============================================================
% OPTIONS
% =============================================================

% false = same sample as Step04 (gender codes 1, 2, 3)
% true  = exclude "In some other way" (code 3), as in final Step06B models
excludeOtherGender = false;

iterationLimit = 500;

%% =============================================================
% LOAD DATA
% =============================================================

T = readtable(dataFile, ...
    'VariableNamingRule','preserve');

fprintf('============================================================\n');
fprintf('STEP 05 - PROPORTIONAL-ODDS ASSUMPTION TEST\n');
fprintf('ALL 9 ORDINAL REGRESSION MODELS\n');
fprintf('Exclude "In some other way" gender: %d\n',excludeOtherGender);
fprintf('============================================================\n\n');

%% =============================================================
% MODEL DEFINITIONS
% =============================================================

modelDomain = {
    'Health / Medicine'
    'News / Journalism'
    'Arts / Creative'
    'Health / Medicine'
    'News / Journalism'
    'Arts / Creative'
    'Health / Medicine'
    'News / Journalism'
    'Arts / Creative'
    };

modelFamily = {
    'Human-AI capability'
    'Human-AI capability'
    'Human-AI capability'
    'Future impact'
    'Future impact'
    'Future impact'
    'Employment impact'
    'Employment impact'
    'Employment impact'
    };

modelOutcome = {
    'Medical diagnosis'
    'News story writing'
    'Song writing'
    'Medical care'
    'News people get'
    'Arts and entertainment'
    'Medical doctors'
    'Journalists'
    'Musicians'
    };

modelVariable = {
    'HUMANVAI_a_W152'
    'HUMANVAI_b_W152'
    'HUMANVAI_d_W152'
    'AIFUTRIMPCT_a_W152'
    'AIFUTRIMPCT_j_W152'
    'AIFUTRIMPCT_f_W152'
    'AIJOBIMPCT_e_W152'
    'AIJOBIMPCT_g_W152'
    'AIJOBIMPCT_i_W152'
    };

if excludeOtherGender
    genderCodes = [1 2];
else
    genderCodes = [1 2 3];
end

%% =============================================================
% STORAGE
% =============================================================

nModels = 9;

Model             = cell(nModels,1);
Domain            = cell(nModels,1);
OutcomeFamily     = cell(nModels,1);
Outcome           = cell(nModels,1);
OutcomeVariable   = cell(nModels,1);
ModelN            = nan(nModels,1);
PO_Deviance       = nan(nModels,1);
Free_Deviance     = nan(nModels,1);
PO_NumParameters  = nan(nModels,1);
Free_NumParameters= nan(nModels,1);
ChiSquare         = nan(nModels,1);
DF                = nan(nModels,1);
pValue            = nan(nModels,1);
AssumptionResult  = repmat({''},nModels,1);
FitStatus         = repmat({'Not run'},nModels,1);
FitWarnings       = repmat({''},nModels,1);

%% =============================================================
% LOOP THROUGH ALL 9 MODELS
% =============================================================

for m = 1:nModels

    fprintf('\n============================================================\n');
    fprintf('MODEL %d OF 9\n',m);
    fprintf('%s | %s | %s\n',modelDomain{m},modelFamily{m},modelOutcome{m});
    fprintf('============================================================\n');

    Model{m}           = sprintf('Model %02d',m);
    Domain{m}          = modelDomain{m};
    OutcomeFamily{m}   = modelFamily{m};
    Outcome{m}         = modelOutcome{m};
    OutcomeVariable{m} = modelVariable{m};

    %% ---------------------------------------------------------
    % VARIABLES
    % ----------------------------------------------------------

    Yraw = T.(modelVariable{m});

    Age       = T.F_AGECAT;
    Gender    = T.F_GENDER;
    Education = T.F_EDUCCAT;
    Income    = T.F_INC_TIER2;
    Race      = T.F_RACETHNMOD;
    Ideology  = T.F_IDEO;
    Party     = T.F_PARTYSUM_FINAL;

    AIHeard   = T.AI_HEARD_W152;
    Concern   = T.CNCEXC_W152;
    AIUse     = T.USEAI_W152;
    AIControl = T.AICONTROL1_W152;

    W = T.WEIGHT_W152;

    %% ---------------------------------------------------------
    % VALID OUTCOME
    % ----------------------------------------------------------

    if startsWith(modelVariable{m},'HUMANVAI')
        validOutcome = ismember(Yraw,[1 2 3]);
    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')
        validOutcome = ismember(Yraw,1:5);
    elseif startsWith(modelVariable{m},'AIJOBIMPCT')
        validOutcome = ismember(Yraw,[1 2 3]);
    end

    %% ---------------------------------------------------------
    % VALID PREDICTORS (complete cases)
    % ----------------------------------------------------------

    validPredictors = ...
        ismember(Age,[1 2 3 4]) & ...
        ismember(Gender,genderCodes) & ...
        ismember(Education,[1 2 3]) & ...
        ismember(Income,[1 2 3]) & ...
        ismember(Race,[1 2 3 4 5]) & ...
        ismember(Ideology,[1 2 3 4 5]) & ...
        ismember(Party,[1 2]) & ...
        ismember(AIHeard,[1 2 3]) & ...
        ismember(Concern,[1 2 3]) & ...
        ismember(AIUse,[1 2 3 4 5]) & ...
        ismember(AIControl,[1 2 3 4 5]) & ...
        ~ismissing(W);

    keep = validOutcome & validPredictors;
    nModel = sum(keep);
    ModelN(m) = nModel;

    fprintf('Complete-case N = %d\n',nModel);

    %% =========================================================
    % OUTCOME CODING (favorable -> unfavorable, as in Step04)
    % =========================================================

    tmp = Yraw(keep);

    if startsWith(modelVariable{m},'HUMANVAI')

        % 1 = AI better, 2 = About the same, 3 = AI worse
        y = zeros(nModel,1);
        y(tmp == 1) = 1;
        y(tmp == 3) = 2;
        y(tmp == 2) = 3;

        Y = categorical(y,[1 2 3], ...
            {'AI better','About the same','AI worse'}, ...
            'Ordinal',true);

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

        % Pew coding already 1 Very positive -> 5 Very negative
        Y = categorical(tmp,[1 2 3 4 5], ...
            {'Very positive','Somewhat positive', ...
             'Equal positive/negative','Somewhat negative', ...
             'Very negative'}, ...
            'Ordinal',true);

    elseif startsWith(modelVariable{m},'AIJOBIMPCT')

        % 1 = More jobs, 2 = Little/no difference, 3 = Fewer jobs
        y = zeros(nModel,1);
        y(tmp == 1) = 1;
        y(tmp == 3) = 2;
        y(tmp == 2) = 3;

        Y = categorical(y,[1 2 3], ...
            {'More jobs','Little/no difference','Fewer jobs'}, ...
            'Ordinal',true);

    end

    %% =========================================================
    % SAME 30-COLUMN DESIGN MATRIX USED IN STEP04
    % =========================================================

    AgeK       = Age(keep);
    GenderK    = Gender(keep);
    EducationK = Education(keep);
    IncomeK    = Income(keep);
    RaceK      = Race(keep);
    IdeologyK  = Ideology(keep);
    PartyK     = Party(keep);
    AIHeardK   = AIHeard(keep);
    ConcernK   = Concern(keep);
    AIUseK     = AIUse(keep);
    AIControlK = AIControl(keep);

    X = zeros(nModel,30);

    % AGE (ref 18-29)
    X(:,1) = AgeK(:) == 2;
    X(:,2) = AgeK(:) == 3;
    X(:,3) = AgeK(:) == 4;

    % GENDER (ref Man)
    X(:,4) = GenderK(:) == 2;
    X(:,5) = GenderK(:) == 3;

    % EDUCATION (ref HS or less)
    X(:,6) = EducationK(:) == 2;
    X(:,7) = EducationK(:) == 1;

    % INCOME (ref lower)
    X(:,8) = IncomeK(:) == 2;
    X(:,9) = IncomeK(:) == 3;

    % RACE / ETHNICITY (ref White non-Hispanic)
    X(:,10) = RaceK(:) == 2;
    X(:,11) = RaceK(:) == 3;
    X(:,12) = RaceK(:) == 4;
    X(:,13) = RaceK(:) == 5;

    % IDEOLOGY (ref Moderate)
    X(:,14) = IdeologyK(:) == 1;
    X(:,15) = IdeologyK(:) == 2;
    X(:,16) = IdeologyK(:) == 4;
    X(:,17) = IdeologyK(:) == 5;

    % PARTY (ref Republican/Lean Rep)
    X(:,18) = PartyK(:) == 2;

    % AI AWARENESS (ref Nothing at all)
    X(:,19) = AIHeardK(:) == 2;
    X(:,20) = AIHeardK(:) == 1;

    % CONCERN / EXCITEMENT (ref Equally)
    X(:,21) = ConcernK(:) == 1;
    X(:,22) = ConcernK(:) == 2;

    % AI INTERACTION (ref Less often)
    X(:,23) = AIUseK(:) == 4;
    X(:,24) = AIUseK(:) == 3;
    X(:,25) = AIUseK(:) == 2;
    X(:,26) = AIUseK(:) == 1;

    % AI CONTROL (ref None)
    X(:,27) = AIControlK(:) == 4;
    X(:,28) = AIControlK(:) == 3;
    X(:,29) = AIControlK(:) == 2;
    X(:,30) = AIControlK(:) == 1;

    if excludeOtherGender
        X(:,5) = [];   % gender code 3 column is empty when excluded
    end

    X = double(X);
    weights = W(keep);

    %% =========================================================
    % FIT BOTH MODELS (protected)
    % =========================================================

    warnText = '';

    try

        fprintf('Fitting proportional-odds model...\n');
        lastwarn('');
        mdlPO = fitmnr( ...
            X,Y, ...
            ModelType='ordinal', ...
            Link='logit', ...
            IncludeClassInteractions=false, ...
            Weights=weights, ...
            IterationLimit=iterationLimit);
        [wMsg,~] = lastwarn;
        if ~isempty(wMsg)
            warnText = ['PO: ' wMsg];
        end

        fprintf('Fitting non-parallel ordinal model...\n');
        lastwarn('');
        mdlFree = fitmnr( ...
            X,Y, ...
            ModelType='ordinal', ...
            Link='logit', ...
            IncludeClassInteractions=true, ...
            Weights=weights, ...
            IterationLimit=iterationLimit);
        [wMsg,~] = lastwarn;
        if ~isempty(wMsg)
            warnText = strtrim([warnText ' | NonParallel: ' wMsg]);
        end

        %% -----------------------------------------------------
        % DEVIANCE-DIFFERENCE TEST
        % ------------------------------------------------------

        devPO   = mdlPO.Deviance;
        devFree = mdlFree.Deviance;

        nParPO   = height(mdlPO.Coefficients);
        nParFree = height(mdlFree.Coefficients);

        chi2 = devPO - devFree;
        df   = nParFree - nParPO;

        % Numerical protection
        if chi2 < 0 && abs(chi2) < 1e-8
            chi2 = 0;
        end

        p = 1 - chi2cdf(chi2,df);

        if p >= 0.05
            resultText = 'No evidence of proportional-odds violation';
        else
            resultText = 'Evidence of proportional-odds violation';
        end

        PO_Deviance(m)        = devPO;
        Free_Deviance(m)      = devFree;
        PO_NumParameters(m)   = nParPO;
        Free_NumParameters(m) = nParFree;
        ChiSquare(m)          = chi2;
        DF(m)                 = df;
        pValue(m)             = p;
        AssumptionResult{m}   = resultText;

        if isempty(warnText)
            FitStatus{m} = 'OK';
        else
            FitStatus{m} = 'OK with warning';
        end

        fprintf('\nPO deviance           = %.4f\n',devPO);
        fprintf('Non-parallel deviance = %.4f\n',devFree);
        fprintf('Chi-square            = %.4f\n',chi2);
        fprintf('df                    = %d\n',df);
        fprintf('p-value               = %.10g\n',p);
        fprintf('Result                = %s\n',resultText);

    catch ME

        FitStatus{m} = ['FAILED: ' ME.message];
        fprintf(2,'\nModel %d failed: %s\n',m,ME.message);

    end

    FitWarnings{m} = warnText;
    if ~isempty(warnText)
        fprintf('Warning(s): %s\n',warnText);
    end

    %% ---------------------------------------------------------
    % SAVE AFTER EVERY MODEL (partial results kept)
    % ----------------------------------------------------------

    AssumptionTable = table( ...
        Model,Domain,OutcomeFamily,Outcome,OutcomeVariable, ...
        ModelN,PO_Deviance,Free_Deviance, ...
        PO_NumParameters,Free_NumParameters, ...
        ChiSquare,DF,pValue,AssumptionResult, ...
        FitStatus,FitWarnings);

    AssumptionTable.Properties.VariableNames = {
        'Model'
        'Domain'
        'Outcome_Family'
        'Outcome'
        'Outcome_Variable'
        'Model_N'
        'PO_Deviance'
        'NonParallel_Deviance'
        'PO_NumParameters'
        'NonParallel_NumParameters'
        'ChiSquare'
        'DF'
        'p_Value'
        'Assumption_Result'
        'Fit_Status'
        'Fit_Warnings'
        };

    writetable(AssumptionTable,outFile);

end

%% =============================================================
% DISPLAY
% =============================================================

fprintf('\n\n============================================================\n');
fprintf('PROPORTIONAL-ODDS ASSUMPTION SUMMARY\n');
fprintf('============================================================\n\n');

disp(AssumptionTable(:,{ ...
    'Model','Domain','Outcome_Family','Model_N', ...
    'ChiSquare','DF','p_Value','Assumption_Result','Fit_Status'}));

fprintf('\nModels fitted successfully: %d of %d\n', ...
    sum(startsWith(FitStatus,'OK')),nModels);
fprintf('Model N should match Step04: 3667 3931 3752 2049 2074 2059 1965 1985 1968\n');

fprintf('\n============================================================\n');
fprintf('STEP 05 COMPLETE\n');
fprintf('============================================================\n');
fprintf('Results saved to:\n%s\n',outFile);
