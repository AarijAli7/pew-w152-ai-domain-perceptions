%% PEW W152 - STEP 02B
% NEWS / JOURNALISM DESCRIPTIVE ANALYSIS

clear;
clc;

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

T = readtable(dataFile, 'VariableNamingRule', 'preserve');
w = T.WEIGHT_W152;

fprintf('============================================================\n');
fprintf('STEP 02B - NEWS / JOURNALISM DESCRIPTIVES\n');
fprintf('============================================================\n');

%% Outcome 1: Human-AI capability - news story writing
News_Capability = makeWeightedTable( ...
    T.HUMANVAI_b_W152, w, ...
    [1 2 3 4 99], ...
    {
    'AI would do this better'
    'AI would do this worse'
    'AI would do this about the same'
    'Not sure'
    'Refused / Web blank'
    }, ...
    'HUMANVAI_b_W152');

disp(News_Capability);

writetable(News_Capability, ...
    fullfile(outputFolder, ...
    'Step02B_News_01_News_Story_Capability.csv'));

%% Outcome 2: Future impact - news people get
News_Future = makeWeightedTable( ...
    T.AIFUTRIMPCT_j_W152, w, ...
    [1 2 3 4 5 6 99], ...
    {
    'Very positive'
    'Somewhat positive'
    'Equally positive and negative'
    'Somewhat negative'
    'Very negative'
    'Not sure'
    'Refused / Web blank'
    }, ...
    'AIFUTRIMPCT_j_W152');

disp(News_Future);

writetable(News_Future, ...
    fullfile(outputFolder, ...
    'Step02B_News_02_News_Future_Impact.csv'));

%% Outcome 3: Employment impact - journalists
News_Jobs = makeWeightedTable( ...
    T.AIJOBIMPCT_g_W152, w, ...
    [1 2 3 4 99], ...
    {
    'More jobs'
    'Fewer jobs'
    'Will not make much difference'
    'Not sure'
    'Refused / Web blank'
    }, ...
    'AIJOBIMPCT_g_W152');

disp(News_Jobs);

writetable(News_Jobs, ...
    fullfile(outputFolder, ...
    'Step02B_News_03_Journalists_Jobs.csv'));

fprintf('\nSTEP 02B COMPLETE\n');

function Result = makeWeightedTable(x, w, codes, labels, variableName)

    observed = ~ismissing(x);

    xObs = x(observed);
    wObs = w(observed);

    totalWeight = sum(wObs);

    nCodes = numel(codes);

    Count = zeros(nCodes,1);
    WeightedPercent = zeros(nCodes,1);

    for k = 1:nCodes
        idx = xObs == codes(k);

        Count(k) = sum(idx);
        WeightedPercent(k) = ...
            100 * sum(wObs(idx)) / totalWeight;
    end

    Variable = repmat({variableName}, nCodes, 1);
    Code = codes(:);
    Response = labels(:);

    Result = table( ...
        Variable, Code, Response, Count, WeightedPercent);

end