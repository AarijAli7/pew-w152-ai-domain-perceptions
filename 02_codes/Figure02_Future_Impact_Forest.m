%% FIGURE 2 — FINAL PUBLICATION VERSION
% FUTURE IMPACT — MULTINOMIAL REGRESSION FOREST PLOT
%
% Reference outcome:
%   Very negative
%
% Selected contrasts reported in manuscript:
%   - Very positive vs Very negative
%   - Somewhat positive vs Very negative
%
% Source:
%   FINAL corrected multinomial regression results (Step 06B)
%
% Panels:
%   A. Medical care
%   B. News people get
%   C. Arts and entertainment
%
% Figure displays:
%   - Adjusted relative odds ratio (aROR)
%   - 95% confidence interval
%   - Exact p-value
%
% Forest axis:
%   - Logarithmic
%   - Null/reference line = 1.0
%   - Common scale across all panels
%
% Style:
%   - Black / white / grayscale only
%   - No overall title inside figure
%   - 600-dpi PNG
%   - 600-dpi TIFF
%   - Vector PDF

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
    'Figure02_Future_Impact_Forest_FINAL.png');

pdfFile = fullfile(figureFolder, ...
    'Figure02_Future_Impact_Forest_FINAL.pdf');

tiffFile = fullfile(figureFolder, ...
    'Figure02_Future_Impact_Forest_FINAL.tif');

%% =============================================================
% LOAD FINAL CORRECTED RESULTS
% =============================================================

R = readtable(resultsFile, ...
    'VariableNamingRule','preserve');

%% =============================================================
% FILTER TO FUTURE IMPACT MODELS
% =============================================================

R = R(strcmp(R.Outcome_Family,'Future impact'),:);

%% =============================================================
% PANEL A — MEDICAL CARE
%
% All selected rows:
% Very positive vs Very negative
% =============================================================

medicalOutcomeCategories = {
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    };

medicalPredictors = {
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'
    'Gender: Woman vs Man'
    'Concern: More concerned than excited vs Equal'
    'AI interaction: Several times/week vs Less often'
    'AI interaction: About once/day vs Less often'
    'AI interaction: Several times/day vs Less often'
    'AI interaction: Almost constantly vs Less often'
    };

medicalLabels = {
    'Very positive: Age 50–64 vs 18–29'
    'Very positive: Age ≥65 vs 18–29'
    'Very positive: Woman vs Man'
    'Very positive: More concerned vs equal'
    'Very positive: AI use several times/week vs less often'
    'Very positive: AI use about once/day vs less often'
    'Very positive: AI use several times/day vs less often'
    'Very positive: AI use almost constantly vs less often'
    };

%% =============================================================
% PANEL B — NEWS PEOPLE GET
%
% Includes both:
% Very positive vs Very negative
% Somewhat positive vs Very negative
% =============================================================

newsOutcomeCategories = {
    'Very positive'
    'Somewhat positive'
    'Very positive'
    'Somewhat positive'
    'Very positive'
    'Somewhat positive'
    'Very positive'
    'Very positive'
    'Somewhat positive'
    };

newsPredictors = {
    'Concern: More excited than concerned vs Equal'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    'Concern: More concerned than excited vs Equal'
    'Race: Black non-Hispanic vs White non-Hispanic'
    'AI control: Quite a bit vs None'
    'Race: Hispanic vs White non-Hispanic'
    'AI control: Quite a bit vs None'
    'AI control: Quite a bit vs None'
    };

% IMPORTANT:
% The manuscript specifically reports:
% - More excited: Very positive and Somewhat positive
% - More concerned: Very positive and Somewhat positive
% - Black: Very positive
% - Hispanic: Very positive
% - Quite a bit control: Somewhat positive
%
% Therefore the duplicate AI-control rows above are NOT required.
% Replace with the exact seven manuscript-reported rows below.

newsOutcomeCategories = {
    'Very positive'
    'Somewhat positive'
    'Very positive'
    'Somewhat positive'
    'Very positive'
    'Very positive'
    'Somewhat positive'
    };

newsPredictors = {
    'Concern: More excited than concerned vs Equal'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    'Concern: More concerned than excited vs Equal'
    'Race: Black non-Hispanic vs White non-Hispanic'
    'Race: Hispanic vs White non-Hispanic'
    'AI control: Quite a bit vs None'
    };

newsLabels = {
    'Very positive: More excited vs equal'
    'Somewhat positive: More excited vs equal'
    'Very positive: More concerned vs equal'
    'Somewhat positive: More concerned vs equal'
    'Very positive: Black vs White non-Hispanic'
    'Very positive: Hispanic vs White non-Hispanic'
    'Somewhat positive: Quite a bit control vs none'
    };

%% =============================================================
% PANEL C — ARTS AND ENTERTAINMENT
%
% Primarily Very positive vs Very negative
% plus the explicitly reported Somewhat positive contrast
% for Very liberal vs Moderate.
% =============================================================

artsOutcomeCategories = {
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Very positive'
    'Somewhat positive'
    };

artsPredictors = {
    'Age: 30-49 vs 18-29'
    'Age: 50-64 vs 18-29'
    'Age: 65+ vs 18-29'
    'Concern: More excited than concerned vs Equal'
    'Concern: More concerned than excited vs Equal'
    'Ideology: Very liberal vs Moderate'
    'Ideology: Very liberal vs Moderate'
    };

artsLabels = {
    'Very positive: Age 30–49 vs 18–29'
    'Very positive: Age 50–64 vs 18–29'
    'Very positive: Age ≥65 vs 18–29'
    'Very positive: More excited vs equal'
    'Very positive: More concerned vs equal'
    'Very positive: Very liberal vs moderate'
    'Somewhat positive: Very liberal vs moderate'
    };

%% =============================================================
% EXTRACT EXACT ROWS
% =============================================================

M = getRowsInOrder( ...
    R, ...
    'Medical care', ...
    medicalOutcomeCategories, ...
    medicalPredictors);

N = getRowsInOrder( ...
    R, ...
    'News people get', ...
    newsOutcomeCategories, ...
    newsPredictors);

A = getRowsInOrder( ...
    R, ...
    'Arts and entertainment', ...
    artsOutcomeCategories, ...
    artsPredictors);

%% =============================================================
% COMMON FOREST AXIS
%
% Wider than Figure 1 because some future-impact estimates
% and confidence intervals are substantially larger.
% =============================================================

forestXLim = [0.04 40];

forestXTicks = [ ...
    0.05 ...
    0.10 ...
    0.25 ...
    0.50 ...
    1 ...
    2 ...
    5 ...
    10 ...
    20 ...
    40];

forestXTickLabels = {
    '0.05'
    '0.1'
    '0.25'
    '0.5'
    '1'
    '2'
    '5'
    '10'
    '20'
    '40'
    };

%% =============================================================
% CREATE FIGURE
% =============================================================

fig = figure( ...
    'Color','w', ...
    'Units','inches', ...
    'Position',[0.5 0.5 12.2 13.0], ...
    'PaperPositionMode','auto');

%% 3 rows x 2 columns
% Left  = forest plot
% Right = numerical results

tl = tiledlayout(fig,3,2, ...
    'TileSpacing','compact', ...
    'Padding','compact');

%% =============================================================
% PANEL A — MEDICAL CARE
% =============================================================

axA = nexttile(tl,1);

makeForestAxis( ...
    axA, ...
    M, ...
    medicalLabels, ...
    'A. Medical care (N = 2,039)', ...
    forestXLim, ...
    forestXTicks, ...
    forestXTickLabels);

axAText = nexttile(tl,2);

makeResultsColumn( ...
    axAText, ...
    M, ...
    'aROR (95% CI), p-value');

%% =============================================================
% PANEL B — NEWS PEOPLE GET
% =============================================================

axB = nexttile(tl,3);

makeForestAxis( ...
    axB, ...
    N, ...
    newsLabels, ...
    'B. News people get (N = 2,060)', ...
    forestXLim, ...
    forestXTicks, ...
    forestXTickLabels);

axBText = nexttile(tl,4);

makeResultsColumn( ...
    axBText, ...
    N, ...
    'aROR (95% CI), p-value');

%% =============================================================
% PANEL C — ARTS AND ENTERTAINMENT
% =============================================================

axC = nexttile(tl,5);

makeForestAxis( ...
    axC, ...
    A, ...
    artsLabels, ...
    'C. Arts and entertainment (N = 2,044)', ...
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
% No overall title inside figure.
% =============================================================

annotation(fig,'textbox', ...
    [0.18 0.005 0.42 0.025], ...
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
fprintf('FINAL FIGURE 2 CREATED SUCCESSFULLY\n');
fprintf('============================================================\n');

fprintf('\n600-dpi PNG:\n%s\n',pngFile);
fprintf('\nVector PDF:\n%s\n',pdfFile);
fprintf('\n600-dpi TIFF:\n%s\n',tiffFile);

%% =============================================================
% LOCAL FUNCTION
% EXTRACT EXACT MODEL ROWS IN REQUIRED ORDER
% =============================================================

function S = getRowsInOrder( ...
    R,outcomeName,outcomeCategoryOrder,predictorOrder)

    domainRows = R(strcmp(R.Outcome,outcomeName),:);

    S = domainRows([], :);

    if numel(outcomeCategoryOrder) ~= numel(predictorOrder)

        error(['Outcome-category list and predictor list must ' ...
               'have identical lengths.']);

    end

    for i = 1:numel(predictorOrder)

        idx = ...
            strcmp(domainRows.Outcome_Category, ...
                   outcomeCategoryOrder{i}) & ...
            strcmp(domainRows.Reference_Outcome, ...
                   'Very negative') & ...
            strcmp(domainRows.Predictor, ...
                   predictorOrder{i});

        if sum(idx) ~= 1

            error( ...
                ['Expected exactly one coefficient row for:\n' ...
                 'Outcome = %s\n' ...
                 'Outcome category = %s\n' ...
                 'Predictor = %s\n' ...
                 'Found = %d'], ...
                outcomeName, ...
                outcomeCategoryOrder{i}, ...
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

    y = (n:-1:1)';

    hold(ax,'on');

    %% Null/reference line = 1

    xline(ax, ...
        1, ...
        '--', ...
        'Color',[0.15 0.15 0.15], ...
        'LineWidth',1.2);

    %% Confidence intervals and point estimates

    for i = 1:n

        % CI line
        plot(ax, ...
            [lo(i) hi(i)], ...
            [y(i) y(i)], ...
            '-', ...
            'Color',[0.45 0.45 0.45], ...
            'LineWidth',1.6);

        % Left CI cap
        plot(ax, ...
            [lo(i) lo(i)], ...
            [y(i)-0.10 y(i)+0.10], ...
            '-', ...
            'Color',[0.45 0.45 0.45], ...
            'LineWidth',1.0);

        % Right CI cap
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

    %% Axis settings

    set(ax, ...
        'XScale','log', ...
        'XLim',xLimits, ...
        'XTick',xTicks, ...
        'XTickLabel',xTickLabels, ...
        'YTick',1:n, ...
        'YTickLabel',flipud(labels), ...
        'TickLabelInterpreter','none', ...
        'FontName','Times New Roman', ...
        'FontSize',8.6, ...
        'Color','w', ...
        'XColor',[0 0 0], ...
        'YColor',[0 0 0], ...
        'Box','off', ...
        'LineWidth',0.8);

    ylim(ax,[0 n+1]);

    %% Grid

    grid(ax,'on');

    ax.XGrid = 'on';
    ax.YGrid = 'off';

    ax.GridColor = [0.82 0.82 0.82];
    ax.GridAlpha = 0.50;
    ax.MinorGridAlpha = 0;

    %% Panel title only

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

    cla(ax);

    set(ax, ...
        'XLim',[0 1], ...
        'YLim',[0 n+1], ...
        'XTick',[], ...
        'YTick',[], ...
        'Color','w', ...
        'Box','off', ...
        'Visible','off');

    %% Column header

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

    %% Result rows

    for i = 1:n

        if p(i) < 0.001

            pText = 'p < .001';

        else

            pText = sprintf('p = %.3f',p(i));

            if startsWith(pText,'p = 0.')

                pText = strrep( ...
                    pText, ...
                    'p = 0.', ...
                    'p = .');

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