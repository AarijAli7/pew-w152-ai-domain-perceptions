%% PEW W152 - STEP 03C
% COMPARATIVE ANALYSIS: EMPLOYMENT IMPACT
%
% Domains:
% Health/Medicine = jobs for medical doctors
% News/Journalism = jobs for journalists
% Arts/Creative   = jobs for musicians
%
% Exclusions:
% 4  = Not sure
% 99 = Refused / Web blank
%
% Original Pew coding:
% 1 = More jobs
% 2 = Fewer jobs
% 3 = Will not make much difference
%
% Analysis ordinal coding:
% 1 = Fewer jobs
% 2 = Will not make much difference
% 3 = More jobs
%
% Tests:
% Doctors vs Journalists = Wilcoxon rank-sum
% Doctors vs Musicians   = Wilcoxon rank-sum
% Journalists vs Musicians = Wilcoxon signed-rank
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

D = T.AIJOBIMPCT_e_W152;   % Medical doctors
J = T.AIJOBIMPCT_g_W152;   % Journalists
M = T.AIJOBIMPCT_i_W152;   % Musicians

fprintf('============================================================\n');
fprintf('STEP 03C - EMPLOYMENT IMPACT COMPARISON\n');
fprintf('============================================================\n\n');

%% -------------------------------------------------------------
% IDENTIFY SUBSTANTIVE RESPONSES
% -------------------------------------------------------------

validD = ismember(D,[1 2 3]);
validJ = ismember(J,[1 2 3]);
validM = ismember(M,[1 2 3]);

fprintf('Substantive response N:\n');
fprintf('Medical doctors : %d\n',sum(validD));
fprintf('Journalists     : %d\n',sum(validJ));
fprintf('Musicians       : %d\n\n',sum(validM));

%% -------------------------------------------------------------
% RECODE INTO ORDINAL DIRECTION
%
% Pew:
% 1 = More jobs
% 2 = Fewer jobs
% 3 = Little/no difference
%
% Analysis:
% 1 = Fewer jobs
% 2 = Little/no difference
% 3 = More jobs
%
% Higher score = more favorable employment expectation
% -------------------------------------------------------------

recodeJobs = @(x) ...
    (x==2).*1 + ...
    (x==3).*2 + ...
    (x==1).*3;

D_ord = recodeJobs(D(validD));
J_ord = recodeJobs(J(validJ));
M_ord = recodeJobs(M(validM));

%% =============================================================
% 1. DOCTORS VS JOURNALISTS
% UNPAIRED
% =============================================================

[p_DJ,~,stats_DJ] = ranksum(D_ord,J_ord);

fprintf('DOCTORS VS JOURNALISTS\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test          : Wilcoxon rank-sum / Mann-Whitney U\n');
fprintf('Doctors N     : %d\n',numel(D_ord));
fprintf('Journalists N : %d\n',numel(J_ord));
fprintf('p-value       : %.10g\n\n',p_DJ);

%% =============================================================
% 2. DOCTORS VS MUSICIANS
% UNPAIRED
% =============================================================

[p_DM,~,stats_DM] = ranksum(D_ord,M_ord);

fprintf('DOCTORS VS MUSICIANS\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test          : Wilcoxon rank-sum / Mann-Whitney U\n');
fprintf('Doctors N     : %d\n',numel(D_ord));
fprintf('Musicians N   : %d\n',numel(M_ord));
fprintf('p-value       : %.10g\n\n',p_DM);

%% =============================================================
% 3. JOURNALISTS VS MUSICIANS
% PAIRED
% =============================================================

pairedJM = validJ & validM;

J_pair = recodeJobs(J(pairedJM));
M_pair = recodeJobs(M(pairedJM));

[p_JM,~,stats_JM] = signrank(J_pair,M_pair);

fprintf('JOURNALISTS VS MUSICIANS\n');
fprintf('------------------------------------------------------------\n');
fprintf('Test       : Wilcoxon signed-rank\n');
fprintf('Paired N   : %d\n',sum(pairedJM));
fprintf('p-value    : %.10g\n\n',p_JM);

%% -------------------------------------------------------------
% RAW P-VALUES
% -------------------------------------------------------------

rawP = [
    p_DJ
    p_DM
    p_JM
    ];

Comparison = {
    'Medical doctors vs Journalists'
    'Medical doctors vs Musicians'
    'Journalists vs Musicians'
    };

Test = {
    'Wilcoxon rank-sum'
    'Wilcoxon rank-sum'
    'Wilcoxon signed-rank'
    };

N_Group1 = [
    numel(D_ord)
    numel(D_ord)
    numel(J_pair)
    ];

N_Group2 = [
    numel(J_ord)
    numel(M_ord)
    numel(M_pair)
    ];

%% -------------------------------------------------------------
% HOLM MULTIPLE-COMPARISON CORRECTION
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
fprintf('FINAL EMPLOYMENT IMPACT COMPARATIVE RESULTS\n');
fprintf('============================================================\n');

disp(Results);

%% -------------------------------------------------------------
% SAVE RESULTS
% -------------------------------------------------------------

outFile = fullfile(outputFolder, ...
    'Step03C_Employment_Impact_Comparative_Tests.csv');

writetable(Results,outFile);

fprintf('\n============================================================\n');
fprintf('STEP 03C COMPLETE\n');
fprintf('============================================================\n');
fprintf('Results saved to:\n%s\n',outFile);