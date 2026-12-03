%% PEW W152 - STEP 06
% ALL 9 WEIGHTED MULTINOMIAL LOGISTIC REGRESSION MODELS
%
% Replaces proportional-odds ordinal regression because the
% proportional-odds assumption was violated or could not be
% established reliably.
%
% 3 domains x 3 outcome families = 9 models
%
% Least favorable outcome is deliberately set as the
% REFERENCE OUTCOME category.
%
% INTERPRETATION:
% exp(beta) > 1 =
% greater relative odds of the named outcome category
% versus the least-favorable reference outcome.
%
% Same 11 locked predictors and reference categories are used.

clear;
clc;

%% =============================================================
% PATHS
% =============================================================

dataFile = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');

outputFolder = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs', '_superseded_Step06_initial_models');

%% =============================================================
% LOAD DATA
% =============================================================

T = readtable(dataFile, ...
    'VariableNamingRule','preserve');

fprintf('============================================================\n');
fprintf('STEP 06 - ALL 9 WEIGHTED MULTINOMIAL REGRESSIONS\n');
fprintf('============================================================\n\n');

fprintf('Original dataset N = %d\n\n',height(T));

%% =============================================================
% DEFINE 9 MODELS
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
% LOCKED PREDICTOR CONTRAST NAMES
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
% MASTER STORAGE
% =============================================================

AllResults = table();

SummaryModel = {};
SummaryDomain = {};
SummaryFamily = {};
SummaryOutcome = {};
SummaryVariable = {};
SummaryN = [];
SummaryExcluded = [];
SummaryReferenceOutcome = {};

%% =============================================================
% LOOP THROUGH ALL 9 MODELS
% =============================================================

for m = 1:9

    fprintf('\n============================================================\n');
    fprintf('MODEL %d OF 9\n',m);
    fprintf('%s\n',modelDomain{m});
    fprintf('%s\n',modelFamily{m});
    fprintf('%s\n',modelOutcome{m});
    fprintf('Variable: %s\n',modelVariable{m});
    fprintf('============================================================\n');

    %% ---------------------------------------------------------
    % OUTCOME + PREDICTORS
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

    keep = validOutcome & validPredictors;

    modelN = sum(keep);

    fprintf('Complete-case model N = %d\n',modelN);
    fprintf('Excluded              = %d\n\n',height(T)-modelN);

    tmp = Yraw(keep);

    %% =========================================================
    % RESPONSE CODING
    %
    % fitmnr nominal uses LAST CATEGORY as reference.
    %
    % We therefore make the LEAST FAVORABLE response last.
    % =========================================================

    if startsWith(modelVariable{m},'HUMANVAI')

        % Pew:
        % 1 = AI better
        % 2 = AI worse
        % 3 = About same
        %
        % Desired order:
        % AI better
        % About same
        % AI worse [REFERENCE]

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'AI better', ...
             'About the same', ...
             'AI worse'});

        referenceOutcome = 'AI worse';

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

        % Pew:
        % 1 Very positive
        % 2 Somewhat positive
        % 3 Equal
        % 4 Somewhat negative
        % 5 Very negative [REFERENCE]

        Y = categorical( ...
            tmp, ...
            [1 2 3 4 5], ...
            {'Very positive', ...
             'Somewhat positive', ...
             'Equal positive/negative', ...
             'Somewhat negative', ...
             'Very negative'});

        referenceOutcome = 'Very negative';

    elseif startsWith(modelVariable{m},'AIJOBIMPCT')

        % Pew:
        % 1 More jobs
        % 2 Fewer jobs
        % 3 Little difference
        %
        % Desired:
        % More jobs
        % Little/no difference
        % Fewer jobs [REFERENCE]

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'More jobs', ...
             'Little/no difference', ...
             'Fewer jobs'});

        referenceOutcome = 'Fewer jobs';
    end

    fprintf('Reference outcome = %s\n\n',referenceOutcome);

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

    %% =========================================================
    % EXPLICIT 30-COLUMN DESIGN MATRIX
    % =========================================================

    X = zeros(modelN,30);

    % AGE: reference 18-29
    X(:,1) = AgeK(:) == 2;
    X(:,2) = AgeK(:) == 3;
    X(:,3) = AgeK(:) == 4;

    % GENDER: reference Man
    X(:,4) = GenderK(:) == 2;
    X(:,5) = GenderK(:) == 3;

    % EDUCATION: reference HS or less
    X(:,6) = EducationK(:) == 2;
    X(:,7) = EducationK(:) == 1;

    % INCOME: reference Lower
    X(:,8) = IncomeK(:) == 2;
    X(:,9) = IncomeK(:) == 3;

    % RACE: reference White non-Hispanic
    X(:,10) = RaceK(:) == 2;
    X(:,11) = RaceK(:) == 3;
    X(:,12) = RaceK(:) == 4;
    X(:,13) = RaceK(:) == 5;

    % IDEOLOGY: reference Moderate
    X(:,14) = IdeologyK(:) == 1;
    X(:,15) = IdeologyK(:) == 2;
    X(:,16) = IdeologyK(:) == 4;
    X(:,17) = IdeologyK(:) == 5;

    % PARTY: reference Republican / Lean Republican
    X(:,18) = PartyK(:) == 2;

    % AI AWARENESS: reference Nothing at all
    X(:,19) = AIHeardK(:) == 2;
    X(:,20) = AIHeardK(:) == 1;

    % CONCERN: reference Equal concern/excitement
    X(:,21) = ConcernK(:) == 1;
    X(:,22) = ConcernK(:) == 2;

    % AI INTERACTION: reference Less often
    X(:,23) = AIUseK(:) == 4;
    X(:,24) = AIUseK(:) == 3;
    X(:,25) = AIUseK(:) == 2;
    X(:,26) = AIUseK(:) == 1;

    % AI CONTROL: reference None
    X(:,27) = AIControlK(:) == 4;
    X(:,28) = AIControlK(:) == 3;
    X(:,29) = AIControlK(:) == 2;
    X(:,30) = AIControlK(:) == 1;

    X = double(X);

    weights = W(keep);

    fprintf('Design matrix = %d x %d\n', ...
        size(X,1),size(X,2));

    %% =========================================================
    % FIT WEIGHTED NOMINAL MULTINOMIAL MODEL
    % =========================================================

    mdl = fitmnr( ...
        X, ...
        Y, ...
        ModelType='nominal', ...
        Weights=weights, ...
        IterationLimit=500);

    fprintf('Model fitted successfully.\n\n');

    %% =========================================================
    % EXTRACT COEFFICIENT TABLE
    % =========================================================

    coefTbl = mdl.Coefficients;

    rowNames = string(coefTbl.Properties.RowNames);

    %% ---------------------------------------------------------
    % Determine non-reference outcome categories
    % ----------------------------------------------------------

    cats = categories(Y);

    referenceCategory = string(cats{end});
    nonReferenceCats = string(cats(1:end-1));

    fprintf('MATLAB reference category = %s\n', ...
        referenceCategory);

    %% =========================================================
    % LOOP THROUGH EACH NON-REFERENCE OUTCOME
    % =========================================================

    for c = 1:numel(nonReferenceCats)

        outcomeCategory = nonReferenceCats(c);

        % Coefficient names end with _CategoryName.
        % Select x predictor rows belonging to this outcome.
        categoryTag = "_" + outcomeCategory;

        isCategory = endsWith(rowNames,categoryTag);
        isPredictor = startsWith(rowNames,'x');

        useRows = isCategory & isPredictor;

        beta = coefTbl.Value(useRows);
        SE = coefTbl.SE(useRows);
        pVal = coefTbl.pValue(useRows);

        %% -----------------------------------------------------
        % SAFETY CHECK
        % ------------------------------------------------------

        if numel(beta) ~= numel(predictorNames)

            fprintf('\nCoefficient row names returned by MATLAB:\n');
            disp(rowNames);

            error([ ...
                'Model %d / category %s: expected %d predictor ' ...
                'coefficients but found %d.'], ...
                m, ...
                outcomeCategory, ...
                numel(predictorNames), ...
                numel(beta));
        end

        %% -----------------------------------------------------
        % ADJUSTED RELATIVE ODDS RATIOS + 95% CI
        % ------------------------------------------------------

        aOR = exp(beta);

        CI_Lower = exp(beta - 1.96.*SE);
        CI_Upper = exp(beta + 1.96.*SE);

        %% -----------------------------------------------------
        % BUILD RESULT TABLE
        % ------------------------------------------------------

        nCoef = numel(beta);

        ModelCol = repmat( ...
            {sprintf('Model %02d',m)},nCoef,1);

        DomainCol = repmat( ...
            modelDomain(m),nCoef,1);

        FamilyCol = repmat( ...
            modelFamily(m),nCoef,1);

        OutcomeCol = repmat( ...
            modelOutcome(m),nCoef,1);

        OutcomeVarCol = repmat( ...
            modelVariable(m),nCoef,1);

        ModelNCol = repmat(modelN,nCoef,1);

        ComparisonOutcome = repmat( ...
            {char(outcomeCategory)},nCoef,1);

        ReferenceOutcome = repmat( ...
            {char(referenceCategory)},nCoef,1);

        Predictor = predictorNames;

        ThisResult = table( ...
            ModelCol, ...
            DomainCol, ...
            FamilyCol, ...
            OutcomeCol, ...
            OutcomeVarCol, ...
            ModelNCol, ...
            ComparisonOutcome, ...
            ReferenceOutcome, ...
            Predictor, ...
            beta, ...
            SE, ...
            aOR, ...
            CI_Lower, ...
            CI_Upper, ...
            pVal);

        ThisResult.Properties.VariableNames = {
            'Model'
            'Domain'
            'Outcome_Family'
            'Outcome'
            'Outcome_Variable'
            'Model_N'
            'Outcome_Category'
            'Reference_Outcome'
            'Predictor'
            'Beta'
            'SE'
            'Adjusted_Ratio'
            'CI95_Lower'
            'CI95_Upper'
            'p_Value'
            };

        %% -----------------------------------------------------
        % APPEND MASTER
        % ------------------------------------------------------

        if isempty(AllResults)
            AllResults = ThisResult;
        else
            AllResults = [AllResults; ThisResult];
        end

    end

    %% =========================================================
    % SAVE ALL RESULTS FOR THIS MODEL
    % =========================================================

    thisModelRows = strcmp(AllResults.Model, ...
        sprintf('Model %02d',m));

    IndividualResult = AllResults(thisModelRows,:);

    individualFile = fullfile( ...
        outputFolder, ...
        sprintf('Step06_Model%02d_Multinomial.csv',m));

    writetable(IndividualResult,individualFile);

    %% =========================================================
    % MODEL SUMMARY
    % =========================================================

    SummaryModel{end+1,1} = sprintf('Model %02d',m);
    SummaryDomain{end+1,1} = modelDomain{m};
    SummaryFamily{end+1,1} = modelFamily{m};
    SummaryOutcome{end+1,1} = modelOutcome{m};
    SummaryVariable{end+1,1} = modelVariable{m};
    SummaryN(end+1,1) = modelN;
    SummaryExcluded(end+1,1) = height(T)-modelN;
    SummaryReferenceOutcome{end+1,1} = referenceOutcome;

end

%% =============================================================
% SAVE MASTER RESULTS
% =============================================================

masterFile = fullfile( ...
    outputFolder, ...
    'Step06_All_9_Multinomial_Regression_Results.csv');

writetable(AllResults,masterFile);

%% =============================================================
% SAVE SUMMARY
% =============================================================

ModelSummary = table( ...
    SummaryModel, ...
    SummaryDomain, ...
    SummaryFamily, ...
    SummaryOutcome, ...
    SummaryVariable, ...
    SummaryN, ...
    SummaryExcluded, ...
    SummaryReferenceOutcome);

ModelSummary.Properties.VariableNames = {
    'Model'
    'Domain'
    'Outcome_Family'
    'Outcome'
    'Outcome_Variable'
    'Model_N'
    'Excluded_N'
    'Reference_Outcome'
    };

summaryFile = fullfile( ...
    outputFolder, ...
    'Step06_All_9_Multinomial_Model_Summary.csv');

writetable(ModelSummary,summaryFile);

%% =============================================================
% FINAL DISPLAY
% =============================================================

fprintf('\n============================================================\n');
fprintf('ALL 9 MULTINOMIAL MODELS COMPLETE\n');
fprintf('============================================================\n\n');

disp(ModelSummary);

fprintf('\nMaster results:\n%s\n',masterFile);
fprintf('\nModel summary:\n%s\n',summaryFile);

fprintf('\nINTERPRETATION:\n');
fprintf(['Adjusted ratio > 1 = greater relative odds of the named ' ...
    'response category versus the reference outcome.\n']);
fprintf(['Adjusted ratio < 1 = lower relative odds of the named ' ...
    'response category versus the reference outcome.\n']);