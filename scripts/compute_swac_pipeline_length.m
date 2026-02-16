clc; clear; close all;

%% Purpose
% For each reference temperature T_ref (5 to 15°C, step 0.5°C):
%  1) Load the precomputed isotherm depth matrix (Mat_prof) [GLORYS grid].
%  2) Read GEBCO bathymetric profile parts (part01..part08).
%  3) Associate each coastline point to the nearest valid GLORYS isotherm depth
%     within a 3x3 neighborhood, using Haversine distance.
%  4) Compute pipeline length along the bathymetric profile until reaching the
%     isotherm depth.
%  5) Write ONE concatenated output file per T_ref:
%        swac_global_potential_dataset/pipeline_length/pipeline_length_T_ref.txt
%
% Assumption: this script is located in swac_global_potential_dataset/scripts/

%% ------------------------------------------------------------------------
% Relative paths
% -------------------------------------------------------------------------
scriptDir = fileparts(mfilename('fullpath'));   % .../swac_global_potential_dataset/scripts
repoDir   = fileparts(scriptDir);               % .../swac_global_potential_dataset

% GLORYS/Climatology NetCDF (lon/lat grid)
sourceNc = fullfile(repoDir, 'climatology', 'seawater_temperature_climatology_2000_2020.nc');

% Isotherm depth matrices
isoMatDir = fullfile(repoDir, 'seawater_intake_depth');

% Bathymetric profiles (8 parts)
bathDir = fullfile(repoDir, 'bathymetric_profile');

% Final output directory (one file per T_ref)
outDir = fullfile(repoDir, 'pipeline_length');
if ~exist(outDir, 'dir')
    mkdir(outDir);
end

%% ------------------------------------------------------------------------
% Load GLORYS grid coordinates (only lon/lat are needed here)
% -------------------------------------------------------------------------
ncinfo(sourceNc);
longitude = ncread(sourceNc, "longitude");
latitude  = ncread(sourceNc, "latitude");

% Tolerance used to map coastline point to nearest GLORYS grid point (rounded to 1/12°)
tolerance = 0.001;

% Coastline cleaning thresholds
seuil_inf = -50;   % remove coastline points with altitude < seuil_inf
seuil_sup = 100;   % remove coastline points with altitude > seuil_sup

%% ------------------------------------------------------------------------
% Loop over reference temperatures
% -------------------------------------------------------------------------
for T_ref = 5.0:0.5:15.0

    fprintf('\n=== T_ref = %.1f °C ===\n', T_ref);

    % Load isotherm depth matrix (variable Mat_prof)
    isoMatFile = fullfile(isoMatDir, sprintf('iso_%.1f_matrix.mat', T_ref));
    if ~exist(isoMatFile, 'file')
        warning('Missing iso matrix file: %s (skipping T_ref %.1f)', isoMatFile, T_ref);
        continue;
    end
    S = load(isoMatFile);
    temperature = S.Mat_prof;  % (this is depth)

    % Open final concatenated output file for this temperature
    outFile = fullfile(outDir, sprintf('pipeline_length_%.1f.txt', T_ref));
    fidOut = fopen(outFile, 'w');
    if fidOut == -1
        error('Failed to open output file: %s', outFile);
    end

    % Process each bathymetric profile part and write results directly to fidOut
    for part = 1:8
        tic;

        filePath1 = fullfile(bathDir, sprintf('bathymetric_profiles_part%02d.txt', part));
        if ~exist(filePath1, 'file')
            warning('Missing bathymetric file: %s (skipping)', filePath1);
            continue;
        end

        % Detect import options and specify comment style
        opts = detectImportOptions(filePath1);
        opts.CommentStyle = '>';

        GEBCO_data = readtable(filePath1, opts);

        % Remove last 3 columns
        numColumns = size(GEBCO_data, 2);
        columnsToDelete = (numColumns - 2):numColumns;
        GEBCO_data(:, columnsToDelete) = [];

        GEBCO_array = table2array(GEBCO_data);

        % Convert X_GEBCO from km to m
        GEBCO_array(:,3) = GEBCO_array(:,3) * 1e3;

        %% ----------------------------------------------------------------
        % Coastline point extraction (every 31 rows, centered)
        %% ----------------------------------------------------------------
        start_index = 16;
        step_size  = 31;
        end_index  = size(GEBCO_array, 1) - 16;

        num_coastline_points = ceil((end_index - start_index + 1) / step_size);
        GEBCO_coastline = zeros(num_coastline_points, size(GEBCO_array, 2));

        index_coast = 1;
        index_to_supp = [];  % coastline indices to remove
        count_overall = 0;

        for i = start_index:step_size:end_index
            GEBCO_coastline(index_coast, :) = GEBCO_array(i, :);

            % Remove coastline points with unrealistic altitude
            if GEBCO_coastline(index_coast, 5) > seuil_sup || GEBCO_coastline(index_coast, 5) < seuil_inf
                count_overall = count_overall + 1;
                index_to_supp(count_overall) = index_coast;
            end

            index_coast = index_coast + 1;
        end

        % Remove flagged coastline points AND their full 31-row neighborhood in GEBCO_array
        if ~isempty(index_to_supp)
            indicesToKeep = setdiff(1:size(GEBCO_coastline, 1), index_to_supp);
            newGEBCO_coastline = GEBCO_coastline(indicesToKeep, :);

            index_to_supp_array = zeros(1, length(index_to_supp) * 31);
            idx = 1;
            for k = 1:length(index_to_supp)
                idx_range = (-15 + 31 * index_to_supp(k) - 15 : -15 + 31 * index_to_supp(k) + 15);
                index_to_supp_array(idx:idx + 30) = idx_range;
                idx = idx + 31;
            end

            indicesToKeep2 = setdiff(1:size(GEBCO_array, 1), index_to_supp_array);
            newGEBCO_array = GEBCO_array(indicesToKeep2, :);
        else
            newGEBCO_array = GEBCO_array;
            newGEBCO_coastline = GEBCO_coastline;
        end

        %% ----------------------------------------------------------------
        % Step 1: Map each coastline point to the nearest valid GLORYS depth value
        % within a 3x3 neighborhood, using Haversine distance.
        %% ----------------------------------------------------------------
        nCoast = size(newGEBCO_coastline, 1);

        indices_long = nan(nCoast, 1);
        indices_lat  = nan(nCoast, 1);

        for i = 1:nCoast
            lon_c = round(newGEBCO_coastline(i, 1) * 12) / 12;
            lat_c = round(newGEBCO_coastline(i, 2) * 12) / 12;

            if lon_c == 180
                lon_c = 179.91667;
            end

            idxLon = find(abs(longitude(:) - lon_c) < tolerance, 1);
            idxLat = find(abs(latitude(:)  - lat_c) < tolerance, 1);

            indices_long(i) = idxLon;
            indices_lat(i)  = idxLat;
        end

        long_glorys      = nan(nCoast, 1);
        lat_glorys       = nan(nCoast, 1);
        profondeur_glorys = nan(nCoast, 1);

        haversineDistance = @(latlon1, latlon2) haversine(latlon1, latlon2);

        for i = 1:nCoast

            if isnan(indices_long(i)) || isnan(indices_lat(i))
                continue;
            end

            % Handle borders
            index_min_long = 1; index_max_long = 1;
            index_min_lat  = 1; index_max_lat  = 1;

            if indices_long(i) == 1,                 index_min_long = 0; end
            if indices_long(i) == size(temperature,1), index_max_long = 0; end
            if indices_lat(i)  == 1,                 index_min_lat  = 0; end
            if indices_lat(i)  == size(temperature,2), index_max_lat  = 0; end

            temperature_matrix = temperature( ...
                indices_long(i)-index_min_long : indices_long(i)+index_max_long, ...
                indices_lat(i)-index_min_lat   : indices_lat(i)+index_max_lat);

            vector_temperature = temperature_matrix(:);

            vect_long = longitude(indices_long(i)-index_min_long : indices_long(i)+index_max_long);
            vect_lat  = latitude( indices_lat(i)-index_min_lat   : indices_lat(i)+index_max_lat);

            [long_grid2, lat_grid2] = meshgrid(vect_long, vect_lat);
            Combi_lat_long_grid = double([long_grid2(:), lat_grid2(:)]);

            % Distances from coastline point to the 3x3 grid candidates
            distances = pdist2( ...
                [newGEBCO_coastline(i,2) newGEBCO_coastline(i,1)], ...
                [Combi_lat_long_grid(:,2) Combi_lat_long_grid(:,1)], ...
                haversineDistance);

            temperature_and_distances = [vector_temperature, distances'];
            temperature_and_distances(isnan(temperature_and_distances(:,1)), 2) = NaN;

            [mini, idxMin] = min(temperature_and_distances(:,2));

            if ~isnan(mini)
                d_glorys = distances(idxMin);

                if d_glorys > 15000
                    continue;
                else
                    long_glorys(i)       = Combi_lat_long_grid(idxMin, 1);
                    lat_glorys(i)        = Combi_lat_long_grid(idxMin, 2);
                    profondeur_glorys(i) = temperature_and_distances(idxMin, 1);
                end
            end
        end

        %% ----------------------------------------------------------------
        % Step 2: For each coastline point, compute the along-profile distance
        % until reaching the target depth (profondeur_glorys).
        %% ----------------------------------------------------------------
        index_init = 16;
        counter = 0;

        distance_total = nan(nCoast, 1);
        x_final = nan(nCoast, 1);

        for i = 1:nCoast

            if isnan(profondeur_glorys(i))
                continue;
            end

            index_array_GEBCO = index_init + 31 * (i - 1);

            if (index_array_GEBCO - 15) < 1 || (index_array_GEBCO + 15) > size(newGEBCO_array, 1)
                continue;
            end

            GEBCO_sens1 = newGEBCO_array(index_array_GEBCO - 15, 5);
            GEBCO_sens2 = newGEBCO_array(index_array_GEBCO + 15, 5);

            if GEBCO_sens1 < GEBCO_sens2
                sens = -1;
            else
                sens = 1;
            end

            distance_total(i) = 0;
            x_final(i) = NaN;

            x0 = abs(newGEBCO_array(index_array_GEBCO + sens * counter, 3));
            profondeur_f0 = newGEBCO_array(index_array_GEBCO + sens * counter, 5);

            while counter < 16
                counter = counter + 1;

                idxRow = index_array_GEBCO + sens * counter;
                if idxRow < 1 || idxRow > size(newGEBCO_array, 1)
                    break;
                end

                profondeur_init = newGEBCO_array(idxRow, 5);
                x1 = abs(newGEBCO_array(idxRow, 3));

                distance_pythagore = sqrt((x1 - x0)^2 + (profondeur_init - profondeur_f0)^2);

                x0 = x1;
                profondeur_f0 = profondeur_init;

                distance_total(i) = distance_total(i) + distance_pythagore;

                if abs(profondeur_init) > abs(profondeur_glorys(i))
                    x_final(i) = x1;

                    % Adjust last segment using glorys depth
                    distance_total(i) = distance_total(i) - distance_pythagore + ...
                        sqrt((x1 - x0)^2 + (profondeur_glorys(i) - profondeur_f0)^2);
                    break;
                end
            end

            counter = 0;

            if distance_total(i) == 0 || distance_total(i) > 15000
                distance_total(i) = NaN;
            end
        end

        %% ----------------------------------------------------------------
        % Step 3: Write directly to the final output file (concatenated)
        %% ----------------------------------------------------------------
        Final_Table = [newGEBCO_coastline(:,1), newGEBCO_coastline(:,2), distance_total(:)];

        % Write as space-delimited, one line per point
        
        for r = 1:size(Final_Table, 1)
            fprintf(fidOut, '%.3f %.3f %.1f\n', Final_Table(r,1), Final_Table(r,2), Final_Table(r,3));
        end

        fprintf('Part %02d done for T_ref %.1f (written to %s)\n', part, T_ref, outFile);
        toc;
    end

    fclose(fidOut);
    fprintf('Saved concatenated pipeline length file: %s\n', outFile);

end