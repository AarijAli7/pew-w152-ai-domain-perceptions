%% PEW W152 - STEP 03A
% COMPARATIVE ANALYSIS: HUMAN-AI CAPABILITY
%
% Domains:
% Health/Medicine  = medical diagnosis
% News/Journalism  = news-story writing
% Arts/Creative    = song writing
%
% Exclusions:
% 4  = Not sure
% 99 = Refused / Web blank
%
% Inferential analysis:
% Overall Friedman test
% Pairwise Wilcoxon signed-rank tests
% Holm-adjusted pairwise p-values

clear;
clc;

%% -------------------------------------------------------------
% PATHS
% --------------------------------------------------------------

dataFile = fullfile(fileparts(mfilename('fullpath')), '..', '01_data', 'ATP W152.csv');
outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');

%% -------------------------------------------------------------
% LOAD DATA
% --------------------------------------------------------------

T = readtable(dataFile, 'VariableNamingRule', 'preserve');

M = T.HUMANVAI_a_W152;   % Medical diagnosis
N = T.HUMANVAI_b_W152;   % News writing
A = T.HUMANVAI_d_W152;   % Song writing

%% -------------------------------------------------------------
% EXCLUDE NON-SUBSTANTIVE RESPONSES
% --------------------------------------------------------------

validM = ismember(M,[1 2 3]);
validN = ismember(N,[1 2 3]);
validA = ismember(A,[1 2 3]);

% Complete paired cohort for all three domains
keep = validM & validN & validA;

M = M(keep);
N = N(keep);
A = A(keep);

fprintf('============================================================\n');
fprintf('STEP 03A - HUMAN-AI CAPABILITY COMPARISON\n');
fprintf('============================================================\n');
fprintf('Complete paired substantive N = %d\n\n',sum(keep));

%% -------------------------------------------------------------
% REORDER INTO CONCEPTUAL ORDINAL SCALE
%
% Original Pew:
% 1 = AI better
% 2 = AI worse
% 3 = About the same
%
% Analysis scale:
% 1 = AI worse
% 2 = About the same
% 3 = AI better
% --------------------------------------------------------------

recode = @(x) ...
    (x==2).*1 + ...
    (x==3).*2 + ...
    (x==1).*3;

M_ord = recode(M);
N_ord = recode(N);
A_ord = recode(A);

X = [M_ord N_ord A_ord];

%% -------------------------------------------------------------
% OVERALL FRIEDMAN TEST
% --------------------------------------------------------------

[pFriedman,tblFriedman,statsFriedman] = ...
    friedman(X,1,'off');

fprintf('OVERALL FRIEDMAN TEST\n');
fprintf('------------------------------------------------------------\n');
fprintf('p-value = %.10g\n\n',pFriedman);

%% -------------------------------------------------------------
% PAIRWISE WILCOXON SIGNED-RANK TESTS
% --------------------------------------------------------------

p_MN = signrank(M_ord,N_ord);
p_MA = signrank(M_ord,A_ord);
p_NA = signrank(N_ord,A_ord);

rawP = [p_MN; p_MA; p_NA];

Comparison = {
    'Medicine vs Journalism'
    'Medicine vs Arts'
    'Journalism vs Arts'
    };

%% -------------------------------------------------------------
% HOLM MULTIPLE-COMPARISON CORRECTION
% --------------------------------------------------------------

m = numel(rawP);

[sortedP,order] = sort(rawP);

adjustedSorted = zeros(m,1);

for i = 1:m
    adjustedSorted(i) = min(1,(m-i+1)*sortedP(i));
end

% Enforce monotonicity
for i = 2:m
    adjustedSorted(i) = max( ...
        adjustedSorted(i),adjustedSorted(i-1));
end

adjustedP = zeros(m,1);
adjustedP(order) = adjustedSorted;

%% -------------------------------------------------------------
% CREATE RESULTS TABLE
% --------------------------------------------------------------

PairwiseResults = table( ...
    Comparison, ...
    rawP, ...
    adjustedP);

PairwiseResults.Properties.VariableNames = {
    'Comparison'
    'Raw_p'
    'Holm_Adjusted_p'
    };

fprintf('PAIRWISE WILCOXON SIGNED-RANK TESTS\n');
fprintf('------------------------------------------------------------\n');
disp(PairwiseResults);

%% -------------------------------------------------------------
% SAVE RESULTS
% --------------------------------------------------------------

outFile = fullfile(outputFolder, ...
    'Step03A_Capability_Comparative_Tests.csv');

writetable(PairwiseResults,outFile);

friedmanFile = fullfile(outputFolder, ...
    'Step03A_Capability_Friedman_Result.csv');

FriedmanResult = table( ...
    sum(keep), ...
    pFriedman, ...
    'VariableNames',{'Paired_N','Friedman_p'});

writetable(FriedmanResult,friedmanFile);

%% -------------------------------------------------------------
% FINISH
% --------------------------------------------------------------

fprintf('\n============================================================\n');
fprintf('STEP 03A COMPLETE\n');
fprintf('============================================================\n');
fprintf('Paired N: %d\n',sum(keep));
fprintf('Friedman p = %.10g\n',pFriedman);
fprintf('\nResults saved in:\n%s\n',outputFolder);