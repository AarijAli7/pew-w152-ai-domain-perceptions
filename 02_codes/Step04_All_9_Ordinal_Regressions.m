%% PEW W152 - STEP 04
% ALL 9 WEIGHTED ORDINAL LOGISTIC REGRESSION MODELS
%
% Domains:
%   1. Health / Medicine
%   2. News / Journalism
%   3. Arts / Creative
%
% Outcome families:
%   1. Human-AI capability
%   2. Future impact
%   3. Employment impact
%
% All models use the same 11 locked predictors.
%
% TEMPORARY OUTCOME CODING IS CHOSEN SO THAT:
%
%   aOR > 1 = greater odds of a MORE FAVORABLE AI response
%   aOR < 1 = greater odds of a LESS FAVORABLE AI response
%
% Survey weight:
%   WEIGHT_W152
%
% Missing-data handling:
%   - Not sure / refused outcome responses excluded
%   - Non-substantive predictor responses excluded
%   - Structural split-form missingness not imputed
%   - Model-specific complete-case analysis
%
% Outputs:
%   9 individual regression CSV files
%   1 combined regression CSV file
%   1 model-summary CSV file

clear;
clc;

%% =============================================================
% PATHS
% =============================================================

dataFile = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');

outputFolder = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

%% =============================================================
% LOAD ORIGINAL DATA
% =============================================================

T = readtable(dataFile, ...
    'VariableNamingRule','preserve');

fprintf('============================================================\n');
fprintf('PEW W152 - STEP 04\n');
fprintf('ALL 9 WEIGHTED ORDINAL LOGISTIC REGRESSIONS\n');
fprintf('============================================================\n\n');

fprintf('Original dataset N = %d\n\n',height(T));

%% =============================================================
% DEFINE THE 9 MODELS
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
% LOCKED PREDICTOR REFERENCE CATEGORIES
% =============================================================

% AGE
% Reference = 18-29

% GENDER
% Reference = Man

% EDUCATION
% Reference = High school graduate or less

% INCOME
% Reference = Lower income

% RACE / ETHNICITY
% Reference = White non-Hispanic

% POLITICAL IDEOLOGY
% Reference = Moderate

% PARTY
% Reference = Republican / Lean Republican

% AI AWARENESS
% Reference = Nothing at all

% CONCERN / EXCITEMENT
% Reference = Equally concerned and excited

% AI INTERACTION
% Reference = Less often

% AI CONTROL
% Reference = None

%% =============================================================
% PREDICTOR NAMES
%
% These correspond exactly to the dummy variables built below.
% The omitted category for each predictor is the reference.
% =============================================================

predictorNames = {
    'Age: 30-49 vs 18-29'
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'

    'Gender: Woman vs Man'
    'Gender: Other vs Man'

    'Education: Some college vs High school or less'
    'Education: College graduate+ vs High school or less'

    'Income: Middle vs Lower'
    'Income: Upper vs Lower'

    'Race: Black non-Hispanic vs White non-Hispanic'
    'Race: Hispanic vs White non-Hispanic'
    'Race: Other vs White non-Hispanic'
    'Race: Asian non-Hispanic vs White non-Hispanic'

    'Ideology: Very conservative vs Moderate'
    'Ideology: Conservative vs Moderate'
    'Ideology: Liberal vs Moderate'
    'Ideology: Very liberal vs Moderate'

    'Party: Democrat/Lean Democrat vs Republican/Lean Republican'

    'AI awareness: A little vs Nothing at all'
    'AI awareness: A lot vs Nothing at all'

    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'

    'AI interaction: Several times/week vs Less often'
    'AI interaction: About once/day vs Less often'
    'AI interaction: Several times/day vs Less often'
    'AI interaction: Almost constantly vs Less often'

    'AI control: Not too much vs None'
    'AI control: Some vs None'
    'AI control: Quite a bit vs None'
    'AI control: A great deal vs None'
    };

%% =============================================================
% STORAGE FOR ALL MODELS
% =============================================================

AllResults = table();

SummaryModel = {};
SummaryDomain = {};
SummaryFamily = {};
SummaryOutcome = {};
SummaryVariable = {};
SummaryN = [];
SummaryExcluded = [];

%% =============================================================
% LOOP THROUGH ALL 9 MODELS
% =============================================================

for m = 1:9

    fprintf('\n\n');
    fprintf('============================================================\n');
    fprintf('MODEL %d OF 9\n',m);
    fprintf('%s\n',modelDomain{m});
    fprintf('%s\n',modelFamily{m});
    fprintf('%s\n',modelOutcome{m});
    fprintf('Variable: %s\n',modelVariable{m});
    fprintf('============================================================\n');

    %% ---------------------------------------------------------
    % OUTCOME
    % ----------------------------------------------------------

    Yraw = T.(modelVariable{m});

    %% ---------------------------------------------------------
    % PREDICTORS
    % ----------------------------------------------------------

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
    % VALID OUTCOME RESPONSES
    % ----------------------------------------------------------

    if startsWith(modelVariable{m},'HUMANVAI')

        % Valid substantive categories:
        % 1 = AI better
        % 2 = AI worse
        % 3 = About same

        validOutcome = ismember(Yraw,[1 2 3]);

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

        % Valid substantive categories:
        % 1-5
        % 6 = Not sure excluded
        % 99 = refused excluded

        validOutcome = ismember(Yraw,1:5);

    elseif startsWith(modelVariable{m},'AIJOBIMPCT')

        % Valid substantive categories:
        % 1 = More jobs
        % 2 = Fewer jobs
        % 3 = Little difference

        validOutcome = ismember(Yraw,[1 2 3]);

    end

    %% ---------------------------------------------------------
    % VALID PREDICTOR RESPONSES
    % ----------------------------------------------------------

    validPredictors = ...
        ismember(Age,[1 2 3 4]) & ...
        ismember(Gender,[1 2 3]) & ...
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

    %% ---------------------------------------------------------
    % MODEL-SPECIFIC COMPLETE CASES
    % ----------------------------------------------------------

    keep = validOutcome & validPredictors;

    modelN = sum(keep);

    fprintf('Complete-case model N = %d\n',modelN);
    fprintf('Excluded             = %d\n\n',height(T)-modelN);

    %% =========================================================
    % TEMPORARY OUTCOME RECODING
    % =========================================================

    tmp = Yraw(keep);

    if startsWith(modelVariable{m},'HUMANVAI')

        % ------------------------------------------------------
        % CAPABILITY
        %
        % TEMPORARY REGRESSION ORDER:
        %
        % 1 = AI better
        % 2 = About the same
        % 3 = AI worse
        %
        % OR > 1 = more favorable
        % ------------------------------------------------------

        y = zeros(modelN,1);

        y(tmp == 1) = 1;  % Better
        y(tmp == 3) = 2;  % Same
        y(tmp == 2) = 3;  % Worse

        Y = categorical( ...
            y, ...
            [1 2 3], ...
            {'AI better', ...
             'About the same', ...
             'AI worse'}, ...
            'Ordinal',true);

        outcomeDirection = ...
            'AI better -> About the same -> AI worse';

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

        % ------------------------------------------------------
        % FUTURE IMPACT
        %
        % Pew order already suitable:
        %
        % 1 = Very positive
        % 2 = Somewhat positive
        % 3 = Equally positive/negative
        % 4 = Somewhat negative
        % 5 = Very negative
        %
        % OR > 1 = more favorable
        % ------------------------------------------------------

        y = tmp;

        Y = categorical( ...
            y, ...
            [1 2 3 4 5], ...
            {'Very positive', ...
             'Somewhat positive', ...
             'Equal positive/negative', ...
             'Somewhat negative', ...
             'Very negative'}, ...
            'Ordinal',true);

        outcomeDirection = ...
            ['Very positive -> Somewhat positive -> Equal -> ' ...
             'Somewhat negative -> Very negative'];

    elseif startsWith(modelVariable{m},'AIJOBIMPCT')

        % ------------------------------------------------------
        % EMPLOYMENT IMPACT
        %
        % TEMPORARY REGRESSION ORDER:
        %
        % 1 = More jobs
        % 2 = Little/no difference
        % 3 = Fewer jobs
        %
        % OR > 1 = more favorable
        % ------------------------------------------------------

        y = zeros(modelN,1);

        y(tmp == 1) = 1;  % More jobs
        y(tmp == 3) = 2;  % Little difference
        y(tmp == 2) = 3;  % Fewer jobs

        Y = categorical( ...
            y, ...
            [1 2 3], ...
            {'More jobs', ...
             'Little/no difference', ...
             'Fewer jobs'}, ...
            'Ordinal',true);

        outcomeDirection = ...
            'More jobs -> Little/no difference -> Fewer jobs';

    end

    %% =========================================================
    % BUILD EXPLICIT DUMMY-VARIABLE DESIGN MATRIX
    %
    % Each reference category is omitted.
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

 X = zeros(modelN,30);

% AGE
X(:,1) = AgeK(:) == 2;
X(:,2) = AgeK(:) == 3;
X(:,3) = AgeK(:) == 4;

% GENDER
X(:,4) = GenderK(:) == 2;
X(:,5) = GenderK(:) == 3;

% EDUCATION
X(:,6) = EducationK(:) == 2;
X(:,7) = EducationK(:) == 1;

% INCOME
X(:,8) = IncomeK(:) == 2;
X(:,9) = IncomeK(:) == 3;

% RACE / ETHNICITY
X(:,10) = RaceK(:) == 2;
X(:,11) = RaceK(:) == 3;
X(:,12) = RaceK(:) == 4;
X(:,13) = RaceK(:) == 5;

% IDEOLOGY
X(:,14) = IdeologyK(:) == 1;
X(:,15) = IdeologyK(:) == 2;
X(:,16) = IdeologyK(:) == 4;
X(:,17) = IdeologyK(:) == 5;

% PARTY
X(:,18) = PartyK(:) == 2;

% AI AWARENESS
X(:,19) = AIHeardK(:) == 2;
X(:,20) = AIHeardK(:) == 1;

% CONCERN / EXCITEMENT
X(:,21) = ConcernK(:) == 1;
X(:,22) = ConcernK(:) == 2;

% AI INTERACTION
X(:,23) = AIUseK(:) == 4;
X(:,24) = AIUseK(:) == 3;
X(:,25) = AIUseK(:) == 2;
X(:,26) = AIUseK(:) == 1;

% AI CONTROL
X(:,27) = AIControlK(:) == 4;
X(:,28) = AIControlK(:) == 3;
X(:,29) = AIControlK(:) == 2;
X(:,30) = AIControlK(:) == 1;

X = double(X);

fprintf('Design matrix size = %d x %d\n',size(X,1),size(X,2));

weights = W(keep);

    %% =========================================================
    % FIT WEIGHTED ORDINAL LOGISTIC REGRESSION
    % =========================================================

    mdl = fitmnr( ...
        X, ...
        Y, ...
        ModelType='ordinal', ...
        Link='logit', ...
        Weights=weights);

    %% =========================================================
    % EXTRACT COEFFICIENTS
    % =========================================================

    coefTbl = mdl.Coefficients;

    coefRowNames = string(coefTbl.Properties.RowNames);

    % Ordinal model contains threshold/intercept parameters.
    % Predictor coefficients are identified by x1, x2, ...
    isPredictor = startsWith(coefRowNames,'x');

    beta = coefTbl.Value(isPredictor);
    SE = coefTbl.SE(isPredictor);
    pValue = coefTbl.pValue(isPredictor);

    %% ---------------------------------------------------------
    % SAFETY CHECK
    % ----------------------------------------------------------

    if numel(beta) ~= numel(predictorNames)

        error(['Unexpected number of predictor coefficients in Model ' ...
               num2str(m) ...
               '. Expected ' ...
               num2str(numel(predictorNames)) ...
               ', found ' ...
               num2str(numel(beta)) '.']);

    end

    %% =========================================================
    % ADJUSTED ODDS RATIOS + 95% CI
    % =========================================================

    adjustedOR = exp(beta);

    CI_Lower = exp(beta - 1.96.*SE);
    CI_Upper = exp(beta + 1.96.*SE);

    %% =========================================================
    % RESULTS TABLE FOR THIS MODEL
    % =========================================================

    Model = repmat( ...
        {sprintf('Model %02d',m)}, ...
        numel(beta),1);

    Domain = repmat( ...
        modelDomain(m), ...
        numel(beta),1);

    OutcomeFamily = repmat( ...
        modelFamily(m), ...
        numel(beta),1);

    Outcome = repmat( ...
        modelOutcome(m), ...
        numel(beta),1);

    OutcomeVariable = repmat( ...
        modelVariable(m), ...
        numel(beta),1);

    Model_N = repmat( ...
        modelN, ...
        numel(beta),1);

    OutcomeDirection = repmat( ...
        {outcomeDirection}, ...
        numel(beta),1);

    Predictor = predictorNames;

    ThisResult = table( ...
        Model, ...
        Domain, ...
        OutcomeFamily, ...
        Outcome, ...
        OutcomeVariable, ...
        Model_N, ...
        OutcomeDirection, ...
        Predictor, ...
        beta, ...
        SE, ...
        adjustedOR, ...
        CI_Lower, ...
        CI_Upper, ...
        pValue);

    ThisResult.Properties.VariableNames = {
        'Model'
        'Domain'
        'Outcome_Family'
        'Outcome'
        'Outcome_Variable'
        'Model_N'
        'Outcome_Direction'
        'Predictor'
        'Beta'
        'SE'
        'Adjusted_OR'
        'CI95_Lower'
        'CI95_Upper'
        'p_Value'
        };

    %% ---------------------------------------------------------
    % DISPLAY
    % ----------------------------------------------------------

    fprintf('Outcome direction:\n%s\n\n',outcomeDirection);

    fprintf(['INTERPRETATION:\n' ...
        'aOR > 1 = more favorable AI-related response\n' ...
        'aOR < 1 = less favorable AI-related response\n\n']);

    displayResult = ...
        ThisResult(:,{ ...
        'Predictor', ...
        'Adjusted_OR', ...
        'CI95_Lower', ...
        'CI95_Upper', ...
        'p_Value'});

    disp(displayResult);

    %% ---------------------------------------------------------
    % SAVE INDIVIDUAL MODEL
    % ----------------------------------------------------------

    cleanDomain = strrep(modelDomain{m},' / ','_');
    cleanDomain = strrep(cleanDomain,' ','_');

    cleanFamily = strrep(modelFamily{m},'-','_');
    cleanFamily = strrep(cleanFamily,' ','_');

    individualFile = fullfile( ...
        outputFolder, ...
        sprintf( ...
        'Step04_Model%02d_%s_%s.csv', ...
        m, ...
        cleanDomain, ...
        cleanFamily));

    writetable(ThisResult,individualFile);

    %% ---------------------------------------------------------
    % APPEND TO MASTER TABLE
    % ----------------------------------------------------------

    if isempty(AllResults)
        AllResults = ThisResult;
    else
        AllResults = [AllResults; ThisResult];
    end

    %% ---------------------------------------------------------
    % MODEL SUMMARY
    % ----------------------------------------------------------

    SummaryModel{end+1,1} = sprintf('Model %02d',m);
    SummaryDomain{end+1,1} = modelDomain{m};
    SummaryFamily{end+1,1} = modelFamily{m};
    SummaryOutcome{end+1,1} = modelOutcome{m};
    SummaryVariable{end+1,1} = modelVariable{m};
    SummaryN(end+1,1) = modelN;
    SummaryExcluded(end+1,1) = height(T)-modelN;

end

%% =============================================================
% SAVE MASTER REGRESSION TABLE
% =============================================================

masterFile = fullfile( ...
    outputFolder, ...
    'Step04_All_9_Ordinal_Regression_Results.csv');

writetable(AllResults,masterFile);

%% =============================================================
% SAVE MODEL SUMMARY
% =============================================================

ModelSummary = table( ...
    SummaryModel, ...
    SummaryDomain, ...
    SummaryFamily, ...
    SummaryOutcome, ...
    SummaryVariable, ...
    SummaryN, ...
    SummaryExcluded);

ModelSummary.Properties.VariableNames = {
    'Model'
    'Domain'
    'Outcome_Family'
    'Outcome'
    'Outcome_Variable'
    'Model_N'
    'Excluded_N'
    };

summaryFile = fullfile( ...
    outputFolder, ...
    'Step04_All_9_Ordinal_Regression_Model_Summary.csv');

writetable(ModelSummary,summaryFile);

%% =============================================================
% FINAL DISPLAY
% =============================================================

fprintf('\n\n');
fprintf('============================================================\n');
fprintf('ALL 9 ORDINAL REGRESSION MODELS COMPLETE\n');
fprintf('============================================================\n\n');

disp(ModelSummary);

fprintf('\nCombined regression results saved to:\n');
fprintf('%s\n\n',masterFile);

fprintf('Model summary saved to:\n');
fprintf('%s\n\n',summaryFile);

fprintf(['LOCKED INTERPRETATION FOR ALL MODELS:\n' ...
    'aOR > 1 = greater odds of a MORE FAVORABLE AI response\n' ...
    'aOR < 1 = greater odds of a LESS FAVORABLE AI response\n']);