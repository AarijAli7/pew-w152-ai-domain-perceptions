%% PEW W152 - STEP 02D
% CREATE MANUSCRIPT-READY DESCRIPTIVE TABLE
%
% Combines the 9 domain-specific descriptive CSV outputs into
% one publication-ready Excel table.
%
% Output:
% 05_tables\ (relative to repository root)
% Table1_Descriptive_Distribution.xlsx

clear;
clc;

%% -------------------------------------------------------------
% PATHS
% --------------------------------------------------------------

outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs');
manuscriptFolder = fullfile(fileparts(mfilename('fullpath')), '..', '05_tables');

outFile = fullfile(manuscriptFolder, ...
    'Table1_Descriptive_Distribution.xlsx');

fprintf('============================================================\n');
fprintf('STEP 02D - CREATE MANUSCRIPT DESCRIPTIVE TABLE\n');
fprintf('============================================================\n\n');

%% -------------------------------------------------------------
% LOAD ALL 9 DESCRIPTIVE OUTPUTS
% --------------------------------------------------------------

H_cap = readtable(fullfile(outputFolder, ...
    'Step02A_Health_01_Medical_Diagnosis.csv'));

H_fut = readtable(fullfile(outputFolder, ...
    'Step02A_Health_02_Medical_Care_Future_Impact.csv'));

H_job = readtable(fullfile(outputFolder, ...
    'Step02A_Health_03_Medical_Doctors_Jobs.csv'));

N_cap = readtable(fullfile(outputFolder, ...
    'Step02B_News_01_News_Story_Capability.csv'));

N_fut = readtable(fullfile(outputFolder, ...
    'Step02B_News_02_News_Future_Impact.csv'));

N_job = readtable(fullfile(outputFolder, ...
    'Step02B_News_03_Journalists_Jobs.csv'));

A_cap = readtable(fullfile(outputFolder, ...
    'Step02C_Arts_01_Song_Writing_Capability.csv'));

A_fut = readtable(fullfile(outputFolder, ...
    'Step02C_Arts_02_Arts_Future_Impact.csv'));

A_job = readtable(fullfile(outputFolder, ...
    'Step02C_Arts_03_Musicians_Jobs.csv'));

fprintf('All 9 descriptive output files loaded successfully.\n\n');

%% -------------------------------------------------------------
% CREATE FINAL MANUSCRIPT TABLE ROWS
% --------------------------------------------------------------

OutcomeDimension = {};
Response = {};

Health_n = [];
Health_WtdPct = [];

News_n = [];
News_WtdPct = [];

Arts_n = [];
Arts_WtdPct = [];

%% =============================================================
% SECTION 1: HUMAN-AI CAPABILITY
% =============================================================

rows = {
    'AI would do this better'
    'AI would do this worse'
    'AI would do this about the same'
    'Not sure'
    'Refused / Web blank'
    };

for i = 1:numel(rows)

    response = rows{i};

    OutcomeDimension{end+1,1} = ...
        'Human-AI capability';

    Response{end+1,1} = response;

    idx = strcmp(H_cap.Response, response);
    Health_n(end+1,1) = H_cap.Count(idx);
    Health_WtdPct(end+1,1) = H_cap.WeightedPercent(idx);

    idx = strcmp(N_cap.Response, response);
    News_n(end+1,1) = N_cap.Count(idx);
    News_WtdPct(end+1,1) = N_cap.WeightedPercent(idx);

    idx = strcmp(A_cap.Response, response);
    Arts_n(end+1,1) = A_cap.Count(idx);
    Arts_WtdPct(end+1,1) = A_cap.WeightedPercent(idx);

end

%% =============================================================
% SECTION 2: FUTURE IMPACT
% =============================================================

rows = {
    'Very positive'
    'Somewhat positive'
    'Equally positive and negative'
    'Somewhat negative'
    'Very negative'
    'Not sure'
    'Refused / Web blank'
    };

for i = 1:numel(rows)

    response = rows{i};

    OutcomeDimension{end+1,1} = ...
        'Future impact';

    Response{end+1,1} = response;

    idx = strcmp(H_fut.Response, response);
    Health_n(end+1,1) = H_fut.Count(idx);
    Health_WtdPct(end+1,1) = H_fut.WeightedPercent(idx);

    idx = strcmp(N_fut.Response, response);
    News_n(end+1,1) = N_fut.Count(idx);
    News_WtdPct(end+1,1) = N_fut.WeightedPercent(idx);

    idx = strcmp(A_fut.Response, response);
    Arts_n(end+1,1) = A_fut.Count(idx);
    Arts_WtdPct(end+1,1) = A_fut.WeightedPercent(idx);

end

%% =============================================================
% SECTION 3: EMPLOYMENT IMPACT
% =============================================================

rows = {
    'More jobs'
    'Fewer jobs'
    'Will not make much difference'
    'Not sure'
    'Refused / Web blank'
    };

for i = 1:numel(rows)

    response = rows{i};

    OutcomeDimension{end+1,1} = ...
        'Employment impact';

    Response{end+1,1} = response;

    idx = strcmp(H_job.Response, response);
    Health_n(end+1,1) = H_job.Count(idx);
    Health_WtdPct(end+1,1) = H_job.WeightedPercent(idx);

    idx = strcmp(N_job.Response, response);
    News_n(end+1,1) = N_job.Count(idx);
    News_WtdPct(end+1,1) = N_job.WeightedPercent(idx);

    idx = strcmp(A_job.Response, response);
    Arts_n(end+1,1) = A_job.Count(idx);
    Arts_WtdPct(end+1,1) = A_job.WeightedPercent(idx);

end

%% -------------------------------------------------------------
% BUILD FINAL TABLE
% --------------------------------------------------------------

FinalTable = table( ...
    OutcomeDimension, ...
    Response, ...
    Health_n, ...
    Health_WtdPct, ...
    News_n, ...
    News_WtdPct, ...
    Arts_n, ...
    Arts_WtdPct);

FinalTable.Properties.VariableNames = {
    'Outcome_Dimension'
    'Response'
    'Health_Medicine_n'
    'Health_Medicine_WeightedPercent'
    'News_Journalism_n'
    'News_Journalism_WeightedPercent'
    'Arts_Creative_n'
    'Arts_Creative_WeightedPercent'
    };

%% -------------------------------------------------------------
% ROUND WEIGHTED PERCENTAGES
% -------------------------------------------------------------

FinalTable.Health_Medicine_WeightedPercent = ...
    round(FinalTable.Health_Medicine_WeightedPercent, 1);

FinalTable.News_Journalism_WeightedPercent = ...
    round(FinalTable.News_Journalism_WeightedPercent, 1);

FinalTable.Arts_Creative_WeightedPercent = ...
    round(FinalTable.Arts_Creative_WeightedPercent, 1);

%% -------------------------------------------------------------
% DISPLAY FINAL TABLE
% -------------------------------------------------------------

fprintf('FINAL MANUSCRIPT TABLE\n');
fprintf('============================================================\n');

disp(FinalTable);

%% -------------------------------------------------------------
% WRITE MAIN TABLE TO EXCEL
% -------------------------------------------------------------

writetable(FinalTable, outFile, ...
    'Sheet', 'Table 1', ...
    'WriteMode', 'overwritesheet');

%% -------------------------------------------------------------
% ADD TITLE AND NOTE SHEET
% -------------------------------------------------------------

TitleNote = {
    'Table 1. Weighted descriptive distributions of AI perceptions across Health/Medicine, News/Journalism, and Arts/Creative domains.'
    ''
    'Note. n values are unweighted respondent counts. Weighted percentages were calculated using WEIGHT_W152.'
    'All observed response categories, including Not sure and Refused/Web blank, are retained in this descriptive table.'
    'Future-impact and employment-impact items were administered using Pew Research Center''s randomized split-form design.'
    };

writecell(TitleNote, outFile, ...
    'Sheet', 'Table Notes', ...
    'Range', 'A1');
%% -------------------------------------------------------------
% CREATE DOCX COPY FROM THE XLSX TABLE
% -------------------------------------------------------------

docxFile = fullfile(manuscriptFolder, ...
    'Table1_Descriptive_Distribution.docx');

psCommand = sprintf([ ...
    'powershell -Command "' ...
    '$e=New-Object -ComObject Excel.Application; ' ...
    '$e.Visible=$false; ' ...
    '$w=$e.Workbooks.Open(''%s''); ' ...
    '$w.Worksheets.Item(''Table 1'').UsedRange.Copy(); ' ...
    '$word=New-Object -ComObject Word.Application; ' ...
    '$word.Visible=$false; ' ...
    '$d=$word.Documents.Add(); ' ...
    '$word.Selection.PasteExcelTable($false,$false,$false); ' ...
    '$d.SaveAs2(''%s'',16); ' ...
    '$d.Close(); ' ...
    '$word.Quit(); ' ...
    '$w.Close($false); ' ...
    '$e.Quit();"' ...
    ], outFile, docxFile);

status = system(psCommand);

if status == 0
    fprintf('DOCX manuscript table created successfully:\n');
    fprintf('%s\n', docxFile);
else
    warning('DOCX conversion failed.');
end
%% -------------------------------------------------------------
% FINISH
% -------------------------------------------------------------

fprintf('\n============================================================\n');
fprintf('STEP 02D COMPLETE\n');
fprintf('============================================================\n');

fprintf('Manuscript table saved to:\n');
fprintf('%s\n', outFile);