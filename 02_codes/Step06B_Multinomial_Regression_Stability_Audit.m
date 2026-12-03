%% PEW W152 - STEP 06B
% MULTINOMIAL REGRESSION STABILITY CORRECTION + SPARSE-CELL AUDIT
%
% Changes from Step 06:
% 1. F_GENDER = 3 ("In some other way") excluded from regression only
%    because of sparse-data instability.
%
% 2. All other predictor/reference-category choices remain unchanged.
%
% 3. All 9 weighted multinomial logistic models are refitted.
%
% 4. Sparse-cell audit is generated for outcome x predictor-category cells.
%
% 5. Numerical stability audit checks:
%    - finite beta
%    - finite SE
%    - finite adjusted ratio
%    - finite 95% CI
%    - extreme SE values
%
% Outputs:
% - corrected master multinomial results
% - corrected model summary
% - sparse-cell audit
% - numerical stability audit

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
% LOAD DATA
% =============================================================

T = readtable(dataFile, ...
    'VariableNamingRule','preserve');

fprintf('============================================================\n');
fprintf('STEP 06B - MULTINOMIAL REGRESSION STABILITY AUDIT\n');
fprintf('============================================================\n\n');

fprintf('Original dataset N = %d\n\n',height(T));

%% =============================================================
% DEFINE MODELS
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
% LOCKED PREDICTOR CONTRASTS
% =============================================================

predictorNames = {
    'Age: 30-49 vs 18-29'
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'

    'Gender: Woman vs Man'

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

nPredictors = numel(predictorNames);

fprintf('Predictor contrasts per model = %d\n\n',nPredictors);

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

%% Sparse-cell storage

SparseModel = {};
SparseOutcome = {};
SparsePredictorVariable = {};
SparsePredictorCode = [];
SparseOutcomeCode = [];
SparseCellCount = [];

%% Stability storage

StabModel = {};
StabOutcomeCategory = {};
StabPredictor = {};
StabBeta = [];
StabSE = [];
StabRatio = [];
StabLower = [];
StabUpper = [];
StabP = [];
StabProblem = {};

%% =============================================================
% LOOP THROUGH 9 MODELS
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
    % IMPORTANT CHANGE:
    % Gender restricted to 1 = Man and 2 = Woman.
    % Gender code 3 excluded from regression only.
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

    modelN = sum(keep);

    fprintf('Corrected complete-case N = %d\n',modelN);
    fprintf('Excluded                  = %d\n\n',height(T)-modelN);

    %% =========================================================
    % OUTCOME CODING
    % Least favorable category remains reference.
    % =========================================================

    tmp = Yraw(keep);

    if startsWith(modelVariable{m},'HUMANVAI')

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'AI better', ...
             'About the same', ...
             'AI worse'});

        referenceOutcome = 'AI worse';

    elseif startsWith(modelVariable{m},'AIFUTRIMPCT')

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

        Y = categorical( ...
            tmp, ...
            [1 3 2], ...
            {'More jobs', ...
             'Little/no difference', ...
             'Fewer jobs'});

        referenceOutcome = 'Fewer jobs';
    end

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
    % SPARSE-CELL AUDIT
    %
    % Counts outcome x predictor-category combinations.
    % Flag later if count < 10.
    % =========================================================

    auditVars = {
        'Age', AgeK, [1 2 3 4]
        'Gender', GenderK, [1 2]
        'Education', EducationK, [1 2 3]
        'Income', IncomeK, [1 2 3]
        'Race', RaceK, [1 2 3 4 5]
        'Ideology', IdeologyK, [1 2 3 4 5]
        'Party', PartyK, [1 2]
        'AIHeard', AIHeardK, [1 2 3]
        'Concern', ConcernK, [1 2 3]
        'AIUse', AIUseK, [1 2 3 4 5]
        'AIControl', AIControlK, [1 2 3 4 5]
        };

    outcomeCodes = unique(tmp);

    for av = 1:size(auditVars,1)

        varLabel = auditVars{av,1};
        varData = auditVars{av,2};
        varCodes = auditVars{av,3};

        for vc = varCodes

            for oc = outcomeCodes(:)'

                countCell = sum( ...
                    varData == vc & tmp == oc);

                SparseModel{end+1,1} = ...
                    sprintf('Model %02d',m);

                SparseOutcome{end+1,1} = ...
                    modelOutcome{m};

                SparsePredictorVariable{end+1,1} = ...
                    varLabel;

                SparsePredictorCode(end+1,1) = vc;
                SparseOutcomeCode(end+1,1) = oc;
                SparseCellCount(end+1,1) = countCell;

            end
        end
    end

    %% =========================================================
    % EXPLICIT DESIGN MATRIX
    %
    % Now 29 columns because sparse gender-other contrast removed.
    % =========================================================

    X = zeros(modelN,nPredictors);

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

    fprintf('Design matrix = %d x %d\n', ...
        size(X,1),size(X,2));

    %% =========================================================
    % FIT WEIGHTED MULTINOMIAL MODEL
    % =========================================================

    mdl = fitmnr( ...
        X, ...
        Y, ...
        ModelType='nominal', ...
        Weights=weights, ...
        IterationLimit=500);

    fprintf('Model fitted.\n');

    %% =========================================================
    % EXTRACT RESULTS
    % =========================================================

    coefTbl = mdl.Coefficients;
    rowNames = string(coefTbl.Properties.RowNames);

    cats = categories(Y);

    referenceCategory = string(cats{end});
    nonReferenceCats = string(cats(1:end-1));

    for c = 1:numel(nonReferenceCats)

        outcomeCategory = nonReferenceCats(c);

        categoryTag = "_" + outcomeCategory;

        isCategory = endsWith(rowNames,categoryTag);
        isPredictor = startsWith(rowNames,'x');

        useRows = isCategory & isPredictor;

        beta = coefTbl.Value(useRows);
        SE = coefTbl.SE(useRows);
        pVal = coefTbl.pValue(useRows);

        if numel(beta) ~= nPredictors
            error('Unexpected predictor coefficient count in Model %d.',m);
        end

        aOR = exp(beta);

        CI_Lower = exp(beta - 1.96.*SE);
        CI_Upper = exp(beta + 1.96.*SE);

        %% -----------------------------------------------------
        % NUMERICAL STABILITY AUDIT
        % ------------------------------------------------------

        for q = 1:nPredictors

            problem = 'Stable';

            if ~isfinite(beta(q))
                problem = 'Non-finite beta';

            elseif ~isfinite(SE(q))
                problem = 'Non-finite SE';

            elseif SE(q) > 10
                problem = 'Extreme SE';

            elseif ~isfinite(aOR(q))
                problem = 'Non-finite adjusted ratio';

            elseif ~isfinite(CI_Lower(q)) || ...
                   ~isfinite(CI_Upper(q))
                problem = 'Non-finite CI';

            elseif CI_Lower(q) == 0 || ...
                   CI_Upper(q) == Inf
                problem = 'Unbounded CI';
            end

            StabModel{end+1,1} = ...
                sprintf('Model %02d',m);

            StabOutcomeCategory{end+1,1} = ...
                char(outcomeCategory);

            StabPredictor{end+1,1} = ...
                predictorNames{q};

            StabBeta(end+1,1) = beta(q);
            StabSE(end+1,1) = SE(q);
            StabRatio(end+1,1) = aOR(q);
            StabLower(end+1,1) = CI_Lower(q);
            StabUpper(end+1,1) = CI_Upper(q);
            StabP(end+1,1) = pVal(q);
            StabProblem{end+1,1} = problem;

        end

        %% -----------------------------------------------------
        % RESULTS TABLE
        % ------------------------------------------------------

        nCoef = nPredictors;

        ModelCol = repmat( ...
            {sprintf('Model %02d',m)},nCoef,1);

        DomainCol = repmat( ...
            modelDomain(m),nCoef,1);

        FamilyCol = repmat( ...
            modelFamily(m),nCoef,1);

        OutcomeCol = repmat( ...
            modelOutcome(m),nCoef,1);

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

        if isempty(AllResults)
            AllResults = ThisResult;
        else
            AllResults = [AllResults; ThisResult];
        end

    end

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
% SAVE CORRECTED MASTER RESULTS
% =============================================================

masterFile = fullfile( ...
    outputFolder, ...
    'Step06B_All_9_Multinomial_Regression_Corrected.csv');

writetable(AllResults,masterFile);

%% =============================================================
% MODEL SUMMARY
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
    'Step06B_Multinomial_Model_Summary_Corrected.csv');

writetable(ModelSummary,summaryFile);

%% =============================================================
% SPARSE-CELL AUDIT TABLE
% =============================================================

SparseAudit = table( ...
    SparseModel, ...
    SparseOutcome, ...
    SparsePredictorVariable, ...
    SparsePredictorCode, ...
    SparseOutcomeCode, ...
    SparseCellCount);

SparseAudit.Properties.VariableNames = {
    'Model'
    'Outcome'
    'Predictor_Variable'
    'Predictor_Code'
    'Outcome_Code'
    'Cell_Count'
    };

SparseAudit.IsSparse_LT10 = ...
    SparseAudit.Cell_Count < 10;

sparseFile = fullfile( ...
    outputFolder, ...
    'Step06B_Sparse_Cell_Audit.csv');

writetable(SparseAudit,sparseFile);

%% =============================================================
% STABILITY AUDIT TABLE
% =============================================================

StabilityAudit = table( ...
    StabModel, ...
    StabOutcomeCategory, ...
    StabPredictor, ...
    StabBeta, ...
    StabSE, ...
    StabRatio, ...
    StabLower, ...
    StabUpper, ...
    StabP, ...
    StabProblem);

StabilityAudit.Properties.VariableNames = {
    'Model'
    'Outcome_Category'
    'Predictor'
    'Beta'
    'SE'
    'Adjusted_Ratio'
    'CI95_Lower'
    'CI95_Upper'
    'p_Value'
    'Stability_Status'
    };

stabilityFile = fullfile( ...
    outputFolder, ...
    'Step06B_Numerical_Stability_Audit.csv');

writetable(StabilityAudit,stabilityFile);

%% =============================================================
% FINAL SUMMARY
% =============================================================

fprintf('\n============================================================\n');
fprintf('STEP 06B COMPLETE\n');
fprintf('============================================================\n');

fprintf('\nCorrected regression results:\n%s\n',masterFile);

fprintf('\nCorrected model summary:\n%s\n',summaryFile);

fprintf('\nSparse-cell audit:\n%s\n',sparseFile);

fprintf('\nNumerical stability audit:\n%s\n',stabilityFile);

fprintf('\nTotal sparse cells (<10): %d\n', ...
    sum(SparseAudit.IsSparse_LT10));

fprintf('Total unstable coefficient rows: %d\n', ...
    sum(~strcmp(StabilityAudit.Stability_Status,'Stable')));