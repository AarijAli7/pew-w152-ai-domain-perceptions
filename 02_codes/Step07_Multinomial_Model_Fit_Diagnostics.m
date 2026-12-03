%% PEW W152 - STEP 07
% FINAL MULTINOMIAL REGRESSION MODEL-FIT DIAGNOSTICS
%
% For the 9 corrected multinomial logistic regression models:
%
% 1. Fit intercept-only model
% 2. Fit full model with the locked predictors
% 3. Likelihood-ratio comparison
% 4. Report:
%       - Model N
%       - Null deviance
%       - Full deviance
%       - LR chi-square
%       - df
%       - p-value
%       - AIC
%       - BIC
%
% IMPORTANT:
% Gender = "In some other way" remains excluded from
% multivariable regression because of demonstrated sparse-data
% instability.
%
% Same corrected 29-column predictor design used in Step 06B.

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
    'Step07_Multinomial_Model_Fit_Diagnostics.csv');

%% =============================================================
% LOAD DATA
% =============================================================

T = readtable(dataFile, ...
    'VariableNamingRule','preserve');

fprintf('============================================================\n');
fprintf('STEP 07 - MULTINOMIAL MODEL-FIT DIAGNOSTICS\n');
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

%% =============================================================
% RESULT STORAGE
% =============================================================

Model = {};
Domain = {};
OutcomeFamily = {};
Outcome = {};
OutcomeVariable = {};

ModelN = [];
NumOutcomeCategories = [];

NullDeviance = [];
FullDeviance = [];

NullParameters = [];
FullParameters = [];

LR_ChiSquare = [];
LR_df = [];
LR_pValue = [];

AIC = [];
BIC = [];

OverallFit = {};

%% =============================================================
% LOOP THROUGH ALL 9 MODELS
% =============================================================

for m = 1:9

    fprintf('\n============================================================\n');
    fprintf('MODEL %d OF 9\n',m);
    fprintf('%s\n',modelDomain{m});
    fprintf('%s\n',modelFamily{m});
    fprintf('%s\n',modelOutcome{m});
    fprintf('============================================================\n');

    %% ---------------------------------------------------------
    % RAW VARIABLES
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
    % VALID PREDICTORS
    %
    % Same corrected rule as Step 06B:
    % Gender restricted to Man/Woman for regression.
    % ----------------------------------------------------------

    validPredictors = ...
        ismember(Age,[1 2 3 4]) & ...
        ismember(Gender,[1 2]) & ...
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

    fprintf('Corrected complete-case N = %d\n',nModel);

    %% =========================================================
    % OUTCOME CODING
    %
    % Same coding/reference categories as Step 06B.
    % =========================================================

    tmp = Yraw(keep);

    if startsWith(modelVariable{m},'HUMANVAI')

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'AI better', ...
             'About the same', ...
             'AI worse'});

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

        Y = categorical( ...
            tmp, ...
            [1 2 3 4 5], ...
            {'Very positive', ...
             'Somewhat positive', ...
             'Equal positive/negative', ...
             'Somewhat negative', ...
             'Very negative'});

    elseif startsWith(modelVariable{m},'AIJOBIMPCT')

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'More jobs', ...
             'Little/no difference', ...
             'Fewer jobs'});

    end

    nCats = numel(categories(Y));

    %% =========================================================
    % COMPLETE-CASE PREDICTORS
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

    weights = W(keep);

    %% =========================================================
    % CORRECTED 29-COLUMN DESIGN MATRIX
    % =========================================================

    X = zeros(nModel,29);

    % AGE
    X(:,1) = AgeK(:) == 2;
    X(:,2) = AgeK(:) == 3;
    X(:,3) = AgeK(:) == 4;

    % GENDER
    X(:,4) = GenderK(:) == 2;

    % EDUCATION
    X(:,5) = EducationK(:) == 2;
    X(:,6) = EducationK(:) == 1;

    % INCOME
    X(:,7) = IncomeK(:) == 2;
    X(:,8) = IncomeK(:) == 3;

    % RACE
    X(:,9)  = RaceK(:) == 2;
    X(:,10) = RaceK(:) == 3;
    X(:,11) = RaceK(:) == 4;
    X(:,12) = RaceK(:) == 5;

    % IDEOLOGY
    X(:,13) = IdeologyK(:) == 1;
    X(:,14) = IdeologyK(:) == 2;
    X(:,15) = IdeologyK(:) == 4;
    X(:,16) = IdeologyK(:) == 5;

    % PARTY
    X(:,17) = PartyK(:) == 2;

    % AI AWARENESS
    X(:,18) = AIHeardK(:) == 2;
    X(:,19) = AIHeardK(:) == 1;

    % CONCERN / EXCITEMENT
    X(:,20) = ConcernK(:) == 1;
    X(:,21) = ConcernK(:) == 2;

    % AI INTERACTION
    X(:,22) = AIUseK(:) == 4;
    X(:,23) = AIUseK(:) == 3;
    X(:,24) = AIUseK(:) == 2;
    X(:,25) = AIUseK(:) == 1;

    % AI CONTROL
    X(:,26) = AIControlK(:) == 4;
    X(:,27) = AIControlK(:) == 3;
    X(:,28) = AIControlK(:) == 2;
    X(:,29) = AIControlK(:) == 1;

    X = double(X);

    %% =========================================================
    % FIT FULL MODEL
    % =========================================================

    fprintf('Fitting full multinomial model...\n');

    mdlFull = fitmnr( ...
        X, ...
        Y, ...
        ModelType='nominal', ...
        Weights=weights, ...
        IterationLimit=500);

    %% =========================================================
    % FIT INTERCEPT-ONLY MODEL
    %
    % Create a table containing only the outcome.
    % Formula Outcome ~ 1 gives the null model.
    % =========================================================

    fprintf('Fitting intercept-only model...\n');

    NullData = table(Y);
    NullData.Properties.VariableNames = {'Outcome'};

    mdlNull = fitmnr( ...
        NullData, ...
        'Outcome ~ 1', ...
        ModelType='nominal', ...
        Weights=weights, ...
        IterationLimit=500);

    %% =========================================================
    % MODEL FIT VALUES
    % =========================================================

    devNull = mdlNull.Deviance;
    devFull = mdlFull.Deviance;

    kNull = mdlNull.NumCoefficients;
    kFull = mdlFull.NumCoefficients;

    %% ---------------------------------------------------------
    % LIKELIHOOD-RATIO TEST
    % ----------------------------------------------------------

    chi2 = devNull - devFull;

    df = kFull - kNull;

    % Numerical safety
    if chi2 < 0 && abs(chi2) < 1e-8
        chi2 = 0;
    end

    p = chi2cdf(chi2,df,'upper');

    %% =========================================================
    % AIC AND BIC
    %
    % Prefer MATLAB's model criteria when available.
    % =========================================================

    fullCriterion = mdlFull.ModelCriterion;

    modelAIC = fullCriterion.AIC;
    modelBIC = fullCriterion.BIC;

    %% ---------------------------------------------------------
    % OVERALL MODEL INTERPRETATION
    % ----------------------------------------------------------

    if p < 0.05

        fitText = ...
            'Full model significantly improves fit over intercept-only model';

    else

        fitText = ...
            'No significant improvement over intercept-only model';

    end

    %% ---------------------------------------------------------
    % DISPLAY
    % ----------------------------------------------------------

    fprintf('\n');
    fprintf('Outcome categories   = %d\n',nCats);
    fprintf('Null deviance        = %.4f\n',devNull);
    fprintf('Full deviance        = %.4f\n',devFull);
    fprintf('LR chi-square        = %.4f\n',chi2);
    fprintf('df                   = %d\n',df);
    fprintf('p-value              = %.10g\n',p);
    fprintf('AIC                  = %.4f\n',modelAIC);
    fprintf('BIC                  = %.4f\n',modelBIC);
    fprintf('Overall fit          = %s\n',fitText);

    %% ---------------------------------------------------------
    % STORE
    % ----------------------------------------------------------

    Model{end+1,1} = sprintf('Model %02d',m);
    Domain{end+1,1} = modelDomain{m};
    OutcomeFamily{end+1,1} = modelFamily{m};
    Outcome{end+1,1} = modelOutcome{m};
    OutcomeVariable{end+1,1} = modelVariable{m};

    ModelN(end+1,1) = nModel;
    NumOutcomeCategories(end+1,1) = nCats;

    NullDeviance(end+1,1) = devNull;
    FullDeviance(end+1,1) = devFull;

    NullParameters(end+1,1) = kNull;
    FullParameters(end+1,1) = kFull;

    LR_ChiSquare(end+1,1) = chi2;
    LR_df(end+1,1) = df;
    LR_pValue(end+1,1) = p;

    AIC(end+1,1) = modelAIC;
    BIC(end+1,1) = modelBIC;

    OverallFit{end+1,1} = fitText;

end

%% =============================================================
% FINAL DIAGNOSTIC TABLE
% =============================================================

FitDiagnostics = table( ...
    Model, ...
    Domain, ...
    OutcomeFamily, ...
    Outcome, ...
    OutcomeVariable, ...
    ModelN, ...
    NumOutcomeCategories, ...
    NullDeviance, ...
    FullDeviance, ...
    NullParameters, ...
    FullParameters, ...
    LR_ChiSquare, ...
    LR_df, ...
    LR_pValue, ...
    AIC, ...
    BIC, ...
    OverallFit);

FitDiagnostics.Properties.VariableNames = {
    'Model'
    'Domain'
    'Outcome_Family'
    'Outcome'
    'Outcome_Variable'
    'Model_N'
    'Outcome_Categories'
    'Null_Deviance'
    'Full_Deviance'
    'Null_Parameters'
    'Full_Parameters'
    'LR_ChiSquare'
    'LR_df'
    'LR_p_Value'
    'AIC'
    'BIC'
    'Overall_Fit'
    };

%% =============================================================
% DISPLAY SUMMARY
% =============================================================

fprintf('\n\n============================================================\n');
fprintf('FINAL MULTINOMIAL MODEL-FIT SUMMARY\n');
fprintf('============================================================\n\n');

disp(FitDiagnostics(:,{ ...
    'Model', ...
    'Domain', ...
    'Outcome_Family', ...
    'Model_N', ...
    'LR_ChiSquare', ...
    'LR_df', ...
    'LR_p_Value', ...
    'AIC', ...
    'BIC'}));

%% =============================================================
% SAVE
% =============================================================

writetable(FitDiagnostics,outFile);

fprintf('\n============================================================\n');
fprintf('STEP 07 COMPLETE\n');
fprintf('============================================================\n');

fprintf('Diagnostic results saved to:\n');
fprintf('%s\n',outFile);