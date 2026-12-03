%% FIGURE 1 — FINAL PUBLICATION VERSION
% HUMAN-AI CAPABILITY — MULTINOMIAL REGRESSION FOREST PLOT
%
% Primary contrast:
%   AI better vs AI worse
%
% Source:
%   FINAL corrected multinomial regression results (Step 06B)
%
% Panels:
%   A. Medical diagnosis
%   B. News-story writing
%   C. Song writing
%
% Figure displays:
%   - Adjusted relative odds ratio (aROR)
%   - 95% confidence interval
%   - Exact p-value
%
% Forest axis:
%   - Logarithmic
%   - Null/reference line = 1.0
%   - Human-readable tick labels
%
% Style:
%   - Black / white / grayscale only
%   - Publication-ready
%   - 600-dpi PNG + vector PDF

clear;
clc;
close all;

%% =============================================================
% PATHS
% =============================================================

resultsFile = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '03_outputs', 'Step06B_All_9_Multinomial_Regression_Corrected.csv');

figureFolder = ...
    fullfile(fileparts(mfilename('fullpath')), '..', '04_figures');

pngFile = fullfile(figureFolder, ...
    'Figure01_Human_AI_Capability_Forest_FINAL 600.png');

pdfFile = fullfile(figureFolder, ...
    'Figure01_Human_AI_Capability_Forest_FINAL.pdf');

%% =============================================================
% LOAD FINAL CORRECTED RESULTS
% =============================================================

R = readtable(resultsFile, ...
    'VariableNamingRule','preserve');

%% =============================================================
% FILTER:
% HUMAN-AI CAPABILITY
% AI BETTER vs AI WORSE ONLY
% =============================================================

R = R( ...
    strcmp(R.Outcome_Family,'Human-AI capability') & ...
    strcmp(R.Outcome_Category,'AI better') & ...
    strcmp(R.Reference_Outcome,'AI worse'), :);

%% =============================================================
% LOCKED PREDICTORS — EXACTLY THOSE USED IN MANUSCRIPT RESULTS
% =============================================================

medicalPredictors = {
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'
    'Gender: Woman vs Man'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    'AI interaction: Several times/week vs Less often'
    'AI interaction: About once/day vs Less often'
    'AI interaction: Several times/day vs Less often'
    'AI interaction: Almost constantly vs Less often'
    };

newsPredictors = {
    'Education: College graduate+ vs High school or less'
    'Race: Black non-Hispanic vs White non-Hispanic'
    'Race: Hispanic vs White non-Hispanic'
    'Race: Asian non-Hispanic vs White non-Hispanic'
    'Ideology: Very liberal vs Moderate'
    'Party: Democrat/Lean Democrat vs Republican/Lean Republican'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    };

artsPredictors = {
    'Age: 30-49 vs 18-29'
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'
    'Gender: Woman vs Man'
    'Education: College graduate+ vs High school or less'
    'Race: Black non-Hispanic vs White non-Hispanic'
    'Race: Hispanic vs White non-Hispanic'
    'Race: Asian non-Hispanic vs White non-Hispanic'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    };

%% =============================================================
% SHORT DISPLAY LABELS
% =============================================================

medicalLabels = {
    'Age 50–64 vs 18–29'
    'Age ≥65 vs 18–29'
    'Woman vs Man'
    'More excited vs equal'
    'More concerned vs equal'
    'AI use: several times/week vs less often'
    'AI use: about once/day vs less often'
    'AI use: several times/day vs less often'
    'AI use: almost constantly vs less often'
    };

newsLabels = {
    'College graduate+ vs HS or less'
    'Black vs White non-Hispanic'
    'Hispanic vs White non-Hispanic'
    'Asian vs White non-Hispanic'
    'Very liberal vs moderate'
    'Democrat/Lean Dem vs Republican/Lean Rep'
    'More excited vs equal'
    'More concerned vs equal'
    };

artsLabels = {
    'Age 30–49 vs 18–29'
    'Age 50–64 vs 18–29'
    'Age ≥65 vs 18–29'
    'Woman vs Man'
    'College graduate+ vs HS or less'
    'Black vs White non-Hispanic'
    'Hispanic vs White non-Hispanic'
    'Asian vs White non-Hispanic'
    'More excited vs equal'
    'More concerned vs equal'
    };

%% =============================================================
% EXTRACT ROWS IN LOCKED ORDER
% =============================================================

M = getRowsInOrder( ...
    R, ...
    'Medical diagnosis', ...
    medicalPredictors);

N = getRowsInOrder( ...
    R, ...
    'News story writing', ...
    newsPredictors);

A = getRowsInOrder( ...
    R, ...
    'Song writing', ...
    artsPredictors);

%% =============================================================
% COMMON FOREST AXIS LIMITS
%
% One common scale across all 3 panels makes visual comparison valid.
% Current selected estimates lie comfortably inside this range.
% =============================================================

forestXLim = [0.20 4.00];

forestXTicks = [ ...
    0.25 ...
    0.50 ...
    1.00 ...
    2.00 ...
    4.00];

forestXTickLabels = { ...
    '0.25', ...
    '0.5', ...
    '1', ...
    '2', ...
    '4'};

%% =============================================================
% CREATE FIGURE
% =============================================================

fig = figure( ...
    'Color','w', ...
    'Units','inches', ...
    'Position',[0.5 0.5 11.5 13.2], ...
    'PaperPositionMode','auto');

%% Main tiled layout:
% 3 rows × 2 columns
%
% Left column  = forest plot
% Right column = aROR (95% CI), p-value
%
% MATLAB tiledlayout columns have equal widths, so each panel
% uses two coordinated axes. Right result axis is deliberately
% kept visually simple.

tl = tiledlayout(fig,3,2, ...
    'TileSpacing','compact', ...
    'Padding','compact');

%% =============================================================
% PANEL A — MEDICAL DIAGNOSIS
% =============================================================

axA = nexttile(tl,1);

makeForestAxis( ...
    axA, ...
    M, ...
    medicalLabels, ...
    'A. Medical diagnosis (N = 3,643)', ...
    forestXLim, ...
    forestXTicks, ...
    forestXTickLabels);

axAText = nexttile(tl,2);

makeResultsColumn( ...
    axAText, ...
    M, ...
    'aROR (95% CI), p-value');

%% =============================================================
% PANEL B — NEWS-STORY WRITING
% =============================================================

axB = nexttile(tl,3);

makeForestAxis( ...
    axB, ...
    N, ...
    newsLabels, ...
    'B. News-story writing (N = 3,907)', ...
    forestXLim, ...
    forestXTicks, ...
    forestXTickLabels);

axBText = nexttile(tl,4);

makeResultsColumn( ...
    axBText, ...
    N, ...
    'aROR (95% CI), p-value');

%% =============================================================
% PANEL C — SONG WRITING
% =============================================================

axC = nexttile(tl,5);

makeForestAxis( ...
    axC, ...
    A, ...
    artsLabels, ...
    'C. Song writing (N = 3,728)', ...
    forestXLim, ...
    forestXTicks, ...
    forestXTickLabels);

axCText = nexttile(tl,6);

makeResultsColumn( ...
    axCText, ...
    A, ...
    'aROR (95% CI), p-value');

%% =============================================================
% COMMON X-AXIS LABEL
%
% Tiled layout xlabel would center across both plot and text columns.
% Add label beneath the left-column forest plots instead.
% =============================================================

annotation(fig,'textbox', ...
    [0.18 0.005 0.40 0.025], ...
    'String','Adjusted relative odds ratio (log scale)', ...
    'EdgeColor','none', ...
    'HorizontalAlignment','center', ...
    'VerticalAlignment','middle', ...
    'FontName','Times New Roman', ...
    'FontSize',10, ...
    'Color',[0 0 0]);

%% =============================================================
% SAVE OUTPUTS
% =============================================================

tiffFile = fullfile(figureFolder, ...
    'Figure01_Human_AI_Capability_Forest_FINAL 600.tif');

% 600-dpi PNG
exportgraphics(fig, ...
    pngFile, ...
    'Resolution',600, ...
    'BackgroundColor','white');

% Vector PDF
exportgraphics(fig, ...
    pdfFile, ...
    'ContentType','vector', ...
    'BackgroundColor','white');

% 600-dpi TIFF
exportgraphics(fig, ...
    tiffFile, ...
    'Resolution',600, ...
    'BackgroundColor','white');

fprintf('\n============================================================\n');
fprintf('FINAL FIGURE 1 CREATED SUCCESSFULLY\n');
fprintf('============================================================\n');

fprintf('\n600-dpi PNG:\n%s\n',pngFile);
fprintf('\nVector PDF:\n%s\n',pdfFile);
fprintf('\n600-dpi TIFF:\n%s\n',tiffFile);


%% =============================================================
% LOCAL FUNCTION
% EXTRACT ROWS IN EXACT REQUIRED ORDER
% =============================================================

function S = getRowsInOrder(R,outcomeName,predictorOrder)

    domainRows = R(strcmp(R.Outcome,outcomeName),:);

    S = domainRows([], :);

    for i = 1:numel(predictorOrder)

        idx = strcmp( ...
            domainRows.Predictor, ...
            predictorOrder{i});

        if sum(idx) ~= 1

            error( ...
                ['Expected exactly one coefficient row for:\n' ...
                 'Outcome = %s\nPredictor = %s\nFound = %d'], ...
                outcomeName, ...
                predictorOrder{i}, ...
                sum(idx));

        end

        S = [S; domainRows(idx,:)]; %#ok<AGROW>

    end

end

%% =============================================================
% LOCAL FUNCTION
% FOREST PLOT AXIS
% =============================================================

function makeForestAxis( ...
    ax,S,labels,panelTitle,xLimits,xTicks,xTickLabels)

    OR = S.Adjusted_Ratio;
    lo = S.CI95_Lower;
    hi = S.CI95_Upper;

    n = height(S);

    % First predictor at top
    y = (n:-1:1)';

    hold(ax,'on');

    %% ---------------------------------------------------------
    % NULL REFERENCE LINE
    % ----------------------------------------------------------

    xline(ax, ...
        1, ...
        '--', ...
        'Color',[0.15 0.15 0.15], ...
        'LineWidth',1.2);

    %% ---------------------------------------------------------
    % 95% CONFIDENCE INTERVALS + POINT ESTIMATES
    % ----------------------------------------------------------

    for i = 1:n

        % CI line
        plot(ax, ...
            [lo(i) hi(i)], ...
            [y(i) y(i)], ...
            '-', ...
            'Color',[0.45 0.45 0.45], ...
            'LineWidth',1.6);

        % Left end-cap
        plot(ax, ...
            [lo(i) lo(i)], ...
            [y(i)-0.10 y(i)+0.10], ...
            '-', ...
            'Color',[0.45 0.45 0.45], ...
            'LineWidth',1.0);

        % Right end-cap
        plot(ax, ...
            [hi(i) hi(i)], ...
            [y(i)-0.10 y(i)+0.10], ...
            '-', ...
            'Color',[0.45 0.45 0.45], ...
            'LineWidth',1.0);

        % Point estimate
        plot(ax, ...
            OR(i), ...
            y(i), ...
            'o', ...
            'MarkerSize',6.5, ...
            'MarkerFaceColor',[0 0 0], ...
            'MarkerEdgeColor',[0 0 0], ...
            'LineWidth',0.8);

    end

    %% ---------------------------------------------------------
    % FOREST AXIS SETTINGS
    % ----------------------------------------------------------

    set(ax, ...
        'XScale','log', ...
        'XLim',xLimits, ...
        'XTick',xTicks, ...
        'XTickLabel',xTickLabels, ...
        'YTick',1:n, ...
        'YTickLabel',flipud(labels), ...
        'TickLabelInterpreter','none', ...
        'FontName','Times New Roman', ...
        'FontSize',9, ...
        'Color','w', ...
        'XColor',[0 0 0], ...
        'YColor',[0 0 0], ...
        'Box','off', ...
        'LineWidth',0.8);

    ylim(ax,[0 n+1]);

    %% ---------------------------------------------------------
    % GRID
    % ----------------------------------------------------------

    grid(ax,'on');

    ax.XGrid = 'on';
    ax.YGrid = 'off';

    ax.GridColor = [0.82 0.82 0.82];
    ax.GridAlpha = 0.50;
    ax.MinorGridAlpha = 0;

    %% ---------------------------------------------------------
    % PANEL TITLE
    % ----------------------------------------------------------

    title(ax, ...
        panelTitle, ...
        'FontName','Times New Roman', ...
        'FontSize',10.5, ...
        'FontWeight','bold', ...
        'Color',[0 0 0]);

    hold(ax,'off');

end

%% =============================================================
% LOCAL FUNCTION
% DEDICATED RESULTS COLUMN
% =============================================================

function makeResultsColumn(ax,S,columnTitle)

    OR = S.Adjusted_Ratio;
    lo = S.CI95_Lower;
    hi = S.CI95_Upper;
    p  = S.p_Value;

    n = height(S);

    y = (n:-1:1)';

    %% ---------------------------------------------------------
    % CREATE CLEAN TEXT-ONLY AXIS
    % ----------------------------------------------------------

    cla(ax);

    set(ax, ...
        'XLim',[0 1], ...
        'YLim',[0 n+1], ...
        'XTick',[], ...
        'YTick',[], ...
        'Color','w', ...
        'Box','off', ...
        'Visible','off');

    %% ---------------------------------------------------------
    % COLUMN HEADER
    % ----------------------------------------------------------

    text(ax, ...
        0.02, ...
        n+0.72, ...
        columnTitle, ...
        'FontName','Times New Roman', ...
        'FontSize',9.5, ...
        'FontWeight','bold', ...
        'Color',[0 0 0], ...
        'HorizontalAlignment','left', ...
        'VerticalAlignment','middle', ...
        'Clipping','off');

    %% ---------------------------------------------------------
    % RESULTS ROWS
    % ----------------------------------------------------------

    for i = 1:n

        if p(i) < 0.001

            pText = 'p < .001';

        else

            % Standard manuscript format:
            % .002 rather than 0.002
            pText = sprintf('p = %.3f',p(i));

            if startsWith(pText,'p = 0.')
                pText = strrep(pText,'p = 0.','p = .');
            end

        end

        resultText = sprintf( ...
            '%.2f (%.2f–%.2f), %s', ...
            OR(i), ...
            lo(i), ...
            hi(i), ...
            pText);

        text(ax, ...
            0.02, ...
            y(i), ...
            resultText, ...
            'FontName','Times New Roman', ...
            'FontSize',8.7, ...
            'Color',[0 0 0], ...
            'HorizontalAlignment','left', ...
            'VerticalAlignment','middle', ...
            'Clipping','off');

    end

end