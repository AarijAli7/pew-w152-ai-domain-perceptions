%% PEW W152 - STEP 03B
% COMPARATIVE ANALYSIS: FUTURE IMPACT
%
% Domains:
% Health/Medicine = impact on medical care
% News/Journalism = impact on news people get
% Arts/Creative   = impact on arts and entertainment
%
% Exclusions:
% 6  = Not sure
% 99 = Refused / Web blank
%
% Tests:
% Medicine vs Journalism = Wilcoxon rank-sum
% Medicine vs Arts       = Wilcoxon rank-sum
% Journalism vs Arts     = Wilcoxon signed-rank
%
% Holm correction across all three comparisons.

clear;
clc;

%% -------------------------------------------------------------
% PATHS
% -------------------------------------------------------------

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

%% -------------------------------------------------------------
% LOAD DATA
% -------------------------------------------------------------

T = readtable(dataFile, 'VariableNamingRule', 'preserve');

M = T.AIFUTRIMPCT_a_W152;   % Medical care
N = T.AIFUTRIMPCT_j_W152;   % News people get
A = T.AIFUTRIMPCT_f_W152;   % Arts and entertainment

fprintf('============================================================\n');
fprintf('STEP 03B - FUTURE IMPACT COMPARISON\n');
fprintf('============================================================\n\n');

%% -------------------------------------------------------------
% IDENTIFY SUBSTANTIVE RESPONSES
% -------------------------------------------------------------

validM = ismember(M,1:5);
validN = ismember(N,1:5);
validA = ismember(A,1:5);

fprintf('Substantive response N:\n');
fprintf('Medical care           : %d\n',sum(validM));
fprintf('News people get        : %d\n',sum(validN));
fprintf('Arts and entertainment : %d\n\n',sum(validA));

%% -------------------------------------------------------------
% RECODE ORDINAL DIRECTION
%
% Original Pew coding:
% 1 = Very positive
% 2 = Somewhat positive
% 3 = Equally positive and negative
% 4 = Somewhat negative
% 5 = Very negative
%
% Analysis coding:
% 1 = Very negative
% 2 = Somewhat negative
% 3 = Equally positive and negative
% 4 = Somewhat positive
% 5 = Very positive
%
% Higher score = more positive expected impact
% -------------------------------------------------------------

recodeFuture = @(x) 6 - x;

M_ord = recodeFuture(M(validM));
N_ord = recodeFuture(N(validN));
A_ord = recodeFuture(A(validA));

%% =============================================================
% 1. MEDICINE VS JOURNALISM
% UNPAIRED
% =============================================================

[p_MN,~,stats_MN] = ranksum(M_ord,N_ord);

fprintf('MEDICINE VS JOURNALISM\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test       : Wilcoxon rank-sum / Mann-Whitney U\n');
fprintf('Medicine N : %d\n',numel(M_ord));
fprintf('News N     : %d\n',numel(N_ord));
fprintf('p-value    : %.10g\n\n',p_MN);

%% =============================================================
% 2. MEDICINE VS ARTS
% UNPAIRED
% =============================================================

[p_MA,~,stats_MA] = ranksum(M_ord,A_ord);

fprintf('MEDICINE VS ARTS\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test       : Wilcoxon rank-sum / Mann-Whitney U\n');
fprintf('Medicine N : %d\n',numel(M_ord));
fprintf('Arts N     : %d\n',numel(A_ord));
fprintf('p-value    : %.10g\n\n',p_MA);

%% =============================================================
% 3. JOURNALISM VS ARTS
% PAIRED
% =============================================================

pairedNA = validN & validA;

N_pair = recodeFuture(N(pairedNA));
A_pair = recodeFuture(A(pairedNA));

[p_NA,~,stats_NA] = signrank(N_pair,A_pair);

fprintf('JOURNALISM VS ARTS\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test       : Wilcoxon signed-rank\n');
fprintf('Paired N   : %d\n',sum(pairedNA));
fprintf('p-value    : %.10g\n\n',p_NA);

%% -------------------------------------------------------------
% RAW P-VALUES
% -------------------------------------------------------------

rawP = [
    p_MN
    p_MA
    p_NA
    ];

Comparison = {
    'Medicine vs Journalism'
    'Medicine vs Arts'
    'Journalism vs Arts'
    };

Test = {
    'Wilcoxon rank-sum'
    'Wilcoxon rank-sum'
    'Wilcoxon signed-rank'
    };

N_Group1 = [
    numel(M_ord)
    numel(M_ord)
    numel(N_pair)
    ];

N_Group2 = [
    numel(N_ord)
    numel(A_ord)
    numel(A_pair)
    ];

%% -------------------------------------------------------------
% HOLM CORRECTION
% -------------------------------------------------------------

m = numel(rawP);

[sortedP,order] = sort(rawP);

adjustedSorted = zeros(m,1);

for i = 1:m
    adjustedSorted(i) = ...
        min(1,(m-i+1)*sortedP(i));
end

% Enforce monotonicity
for i = 2:m
    adjustedSorted(i) = ...
        max(adjustedSorted(i),adjustedSorted(i-1));
end

Holm_Adjusted_p = zeros(m,1);
Holm_Adjusted_p(order) = adjustedSorted;

%% -------------------------------------------------------------
% FINAL RESULTS TABLE
% -------------------------------------------------------------

Results = table( ...
    Comparison, ...
    Test, ...
    N_Group1, ...
    N_Group2, ...
    rawP, ...
    Holm_Adjusted_p);

Results.Properties.VariableNames = {
    'Comparison'
    'Test'
    'N_Group1'
    'N_Group2'
    'Raw_p'
    'Holm_Adjusted_p'
    };

fprintf('============================================================\n');
fprintf('FINAL FUTURE IMPACT COMPARATIVE RESULTS\n');
fprintf('============================================================\n');

disp(Results);

%% -------------------------------------------------------------
% SAVE RESULTS
% -------------------------------------------------------------

outFile = fullfile(outputFolder, ...
    'Step03B_Future_Impact_Comparative_Tests.csv');

writetable(Results,outFile);

fprintf('\n============================================================\n');
fprintf('STEP 03B COMPLETE\n');
fprintf('============================================================\n');

fprintf('Results saved to:\n%s\n',outFile);