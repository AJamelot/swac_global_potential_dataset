clc; clear; close all;

%% Purpose
% Read SWAC pipeline-length datasets (one file per isotherm) and compute:
%  - Coastal points category counts (US / Asia / Europe) for each isotherm
%  - Metrics relative to the 5.0°C baseline:
%       * Coastline point increase rate (%)
%       * Average length reduction (km)
%       * Standard deviation of length reduction (km)
%
% Output (semicolon-separated CSV) written to swac_global_potential_dataset/metrics/:
%   - swac_coastal_points_summary.csv
%   - swac_metrics_summary.csv
%
% Assumption: this script is located in swac_global_potential_dataset/scripts/

%% ------------------------------------------------------------------------
% Relative paths
% -------------------------------------------------------------------------
scriptDir = fileparts(mfilename('fullpath'));   % .../swac_global_potential_dataset/scripts
repoDir   = fileparts(scriptDir);               % .../swac_global_potential_dataset

pipelineDir = fullfile(repoDir, 'pipeline_length');
metricsDir  = fullfile(repoDir, 'metrics');

if ~exist(metricsDir, 'dir')
    mkdir(metricsDir);
end

outCoastal = fullfile(metricsDir, 'swac_coastal_points_summary.csv');
outMetrics = fullfile(metricsDir, 'swac_metrics_summary.csv');

%% ------------------------------------------------------------------------
% Settings
% -------------------------------------------------------------------------
iso_start = 5.0;
iso_end   = 15.0;
iso_step  = 0.5;
iso_values = iso_start:iso_step:iso_end;

% Distance bins (meters)
edges = [0 2500 5000 7500 10000 15000];

% Regions extents: [lonMin lonMax latMin latMax]
REG.US     = [-134 -36   3 44];
REG.ASIA   = [  67 179 -12 44];
REG.EUROPE = [ -14  45  34 60];

%% ------------------------------------------------------------------------
% Helper: filter by region
% -------------------------------------------------------------------------
inRegion = @(A, ext) A(:,1) > ext(1) & A(:,1) < ext(2) & A(:,2) > ext(3) & A(:,2) < ext(4);

%% ------------------------------------------------------------------------
% Read baseline (5.0°C) once
% -------------------------------------------------------------------------
baseFile = fullfile(pipelineDir, sprintf('pipeline_length_%.1f.txt', iso_start));
if ~exist(baseFile, 'file')
    error('Missing baseline file: %s', baseFile);
end

baseTbl = readtable(baseFile, 'Delimiter', ' ', 'ReadVariableNames', false);
baseArr = table2array(baseTbl);        % [lon lat dist]
% Keep baseline points with non-missing distance
baseClean = baseArr(~isnan(baseArr(:,3)), :);

%% ------------------------------------------------------------------------
% Open output files (overwrite)
% -------------------------------------------------------------------------
fidC = fopen(outCoastal, 'w');
if fidC == -1, error('Cannot open: %s', outCoastal); end

fidM = fopen(outMetrics, 'w');
if fidM == -1, error('Cannot open: %s', outMetrics); end

%% ------------------------------------------------------------------------
% Main loop over isotherms
% -------------------------------------------------------------------------
for iso = iso_values

    isoFile = fullfile(pipelineDir, sprintf('pipeline_length_%.1f.txt', iso));
    if ~exist(isoFile, 'file')
        warning('Missing file: %s (skipping iso %.1f)', isoFile, iso);
        continue;
    end

    curTbl = readtable(isoFile, 'Delimiter', ' ', 'ReadVariableNames', false);
    curArr = table2array(curTbl);      % [lon lat dist]
    curClean = curArr(~isnan(curArr(:,3)), :);

    % ---------------------------------------------------------------------
    % Build "common points" array like your original approach:
    % [lon lat dist_base dist_cur delta]
    % ---------------------------------------------------------------------
    if size(baseArr,1) == size(curArr,1)
        common = [baseArr(:,1) baseArr(:,2) baseArr(:,3) curArr(:,3)];
        commonTbl = array2table(common);
        commonTbl = rmmissing(commonTbl);            % remove rows where any column is NaN
        commonArr = table2array(commonTbl);
    else

        warning('Row count differs for iso %.1f -> using join on lon/lat', iso);
        T1 = array2table(baseArr, 'VariableNames', {'lon','lat','d0'});
        T2 = array2table(curArr,  'VariableNames', {'lon','lat','d1'});
        T  = innerjoin(T1, T2, 'Keys', {'lon','lat'});
        T  = rmmissing(T);
        commonArr = table2array(T);    % [lon lat d0 d1]
    end

    % delta = current - baseline
    delta = commonArr(:,4) - commonArr(:,3);
    commonArr = [commonArr, delta];    % [lon lat d0 d1 delta]

    % ---------------------------------------------------------------------
    % Region subsets (baseline/current/common)
    % ---------------------------------------------------------------------
    baseUS = baseClean(inRegion(baseClean, REG.US), :);
    curUS  = curClean(inRegion(curClean,  REG.US), :);
    comUS  = commonArr(inRegion(commonArr, REG.US), :);

    baseAS = baseClean(inRegion(baseClean, REG.ASIA), :);
    curAS  = curClean(inRegion(curClean,  REG.ASIA), :);
    comAS  = commonArr(inRegion(commonArr, REG.ASIA), :);

    baseEU = baseClean(inRegion(baseClean, REG.EUROPE), :);
    curEU  = curClean(inRegion(curClean,  REG.EUROPE), :);
    comEU  = commonArr(inRegion(commonArr, REG.EUROPE), :);

    % ---------------------------------------------------------------------
    % Coastline point increase rate (%): current / baseline * 100
    % ---------------------------------------------------------------------
    pctUS = size(curUS,1) / max(size(baseUS,1),1) * 100;
    pctAS = size(curAS,1) / max(size(baseAS,1),1) * 100;
    pctEU = size(curEU,1) / max(size(baseEU,1),1) * 100;

    % ---------------------------------------------------------------------
    % Average / std length reduction (km) on COMMON points:
    % reduction = -(mean(delta))  (delta = current - baseline)
    % ---------------------------------------------------------------------
    meanUS = -mean(comUS(:,5), 'omitnan') / 1000;
    stdUS  =  std(comUS(:,5),  'omitnan') / 1000;

    meanAS = -mean(comAS(:,5), 'omitnan') / 1000;
    stdAS  =  std(comAS(:,5),  'omitnan') / 1000;

    meanEU = -mean(comEU(:,5), 'omitnan') / 1000;
    stdEU  =  std(comEU(:,5),  'omitnan') / 1000;

    % ---------------------------------------------------------------------
    % Coastal point categories for CURRENT iso in each region (meters)
    % Bins: (0,2500], (2500,5000], (5000,7500], (7500,10000], (10000,15000]
    % ---------------------------------------------------------------------
    countBins = @(dist) [ ...
        sum(dist > edges(1) & dist <= edges(2)), ...
        sum(dist > edges(2) & dist <= edges(3)), ...
        sum(dist > edges(3) & dist <= edges(4)), ...
        sum(dist > edges(4) & dist <= edges(5)), ...
        sum(dist > edges(5) & dist <= edges(6))  ...
    ];

    binsUS = countBins(curUS(:,3));
    binsAS = countBins(curAS(:,3));
    binsEU = countBins(curEU(:,3));

    totalUS = sum(binsUS);
    totalAS = sum(binsAS);
    totalEU = sum(binsEU);

    % ---------------------------------------------------------------------
    % Write swac_coastal_points_summary.csv
    % ---------------------------------------------------------------------
    fprintf(fidC, 'Temperature %.1fdegC :;US;Asia;Europe\n', iso);
    fprintf(fidC, '0_to_2.5;%d;%d;%d\n',  binsUS(1), binsAS(1), binsEU(1));
    fprintf(fidC, '2.5_to_5;%d;%d;%d\n',  binsUS(2), binsAS(2), binsEU(2));
    fprintf(fidC, '5_to_7.5;%d;%d;%d\n',  binsUS(3), binsAS(3), binsEU(3));
    fprintf(fidC, '7.5_to_10;%d;%d;%d\n', binsUS(4), binsAS(4), binsEU(4));
    fprintf(fidC, '10_to_15;%d;%d;%d\n',  binsUS(5), binsAS(5), binsEU(5));
    fprintf(fidC, 'Total;%d;%d;%d\n',     totalUS,   totalAS,   totalEU);

    % ---------------------------------------------------------------------
    % Write swac_metrics_summary.csv
    % ---------------------------------------------------------------------
    toComma = @(x) strrep(num2str(x, '%.15g'), '.', ',');

    fprintf(fidM, 'Temperature %.1fdegC :;US;Asia;Europe\n', iso);
    fprintf(fidM, 'Coastline point increase rate (%%);%s;%s;%s\n', ...
        toComma(pctUS), toComma(pctAS), toComma(pctEU));
    fprintf(fidM, 'Average length reduction (km);%s;%s;%s\n', ...
        toComma(meanUS), toComma(meanAS), toComma(meanEU));
    fprintf(fidM, 'Standard deviation of length reduction (km);%s;%s;%s\n', ...
        toComma(stdUS), toComma(stdAS), toComma(stdEU));

end

fclose(fidC);
fclose(fidM);

fprintf('\nSaved:\n  %s\n  %s\n', outCoastal, outMetrics);