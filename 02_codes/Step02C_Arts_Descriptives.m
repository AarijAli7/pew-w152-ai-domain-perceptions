%% PEW W152 - STEP 02C
% ARTS / CREATIVE DESCRIPTIVE ANALYSIS

clear;
clc;

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

T = readtable(dataFile, 'VariableNamingRule', 'preserve');
w = T.WEIGHT_W152;

fprintf('============================================================\n');
fprintf('STEP 02C - ARTS / CREATIVE DESCRIPTIVES\n');
fprintf('============================================================\n');

%% Outcome 1: Human-AI capability - song writing
Arts_Capability = makeWeightedTable( ...
    T.HUMANVAI_d_W152, w, ...
    [1 2 3 4 99], ...
    {
    'AI would do this better'
    'AI would do this worse'
    'AI would do this about the same'
    'Not sure'
    'Refused / Web blank'
    }, ...
    'HUMANVAI_d_W152');

disp(Arts_Capability);

writetable(Arts_Capability, ...
    fullfile(outputFolder, ...
    'Step02C_Arts_01_Song_Writing_Capability.csv'));

%% Outcome 2: Future impact - arts and entertainment
Arts_Future = makeWeightedTable( ...
    T.AIFUTRIMPCT_f_W152, w, ...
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
    'AIFUTRIMPCT_f_W152');

disp(Arts_Future);

writetable(Arts_Future, ...
    fullfile(outputFolder, ...
    'Step02C_Arts_02_Arts_Future_Impact.csv'));

%% Outcome 3: Employment impact - musicians
Arts_Jobs = makeWeightedTable( ...
    T.AIJOBIMPCT_i_W152, w, ...
    [1 2 3 4 99], ...
    {
    'More jobs'
    'Fewer jobs'
    'Will not make much difference'
    'Not sure'
    'Refused / Web blank'
    }, ...
    'AIJOBIMPCT_i_W152');

disp(Arts_Jobs);

writetable(Arts_Jobs, ...
    fullfile(outputFolder, ...
    'Step02C_Arts_03_Musicians_Jobs.csv'));

fprintf('\nSTEP 02C COMPLETE\n');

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