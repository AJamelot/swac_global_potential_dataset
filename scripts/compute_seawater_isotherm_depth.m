clc
clear all
close all

%% Purpose:
% For a given reference temperature (T_ref), find the depth level where
% the temperature first crosses T_ref (first level where temperature becomes < T_ref).
% The crossing depth is computed using linear interpolation.

%% Relative path definition (script assumed in swac_global_potential_dataset/scripts/)
scriptDir = fileparts(mfilename('fullpath'));   % .../swac_global_potential_dataset/scripts
repoDir   = fileparts(scriptDir);               % .../swac_global_potential_dataset

source = fullfile(repoDir, 'climatology', ...
    'seawater_temperature_climatology_2000_2020.nc');

ncid = ncinfo(source);

longitude   = ncread(source,"longitude");
latitude    = ncread(source,"latitude");
temperature = ncread(source,"thetao");
depth       = ncread(source,"depth");

%% Loop over temperatures from 5°C to 15°C
for T_ref = 5:0.5:15

    Mat_prof = zeros(size(temperature,1),size(temperature,2));

    for i = 1:size(temperature,1)
        for j = 1:size(temperature,2)

            Mat_prof(i,j) = NaN; % Initialize with NaN before vertical loop

            for z = 1:(size(temperature,3)-1)

                if temperature(i,j,z) > T_ref && ...
                   temperature(i,j,z+1) < T_ref

                    % Linear interpolation of crossing depth
                    Z_inter = depth(z) + ...
                        (T_ref - temperature(i,j,z)) * ...
                        (depth(z+1) - depth(z)) / ...
                        (temperature(i,j,z+1) - temperature(i,j,z));

                    Mat_prof(i,j) = Z_inter;
                    break
                end
            end
        end
    end

    %% Save iso matrix (relative path)
    outDir = fullfile(repoDir, 'seawater_intake_depth');
    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    name_iso = fullfile(outDir, sprintf('iso_%.1f_matrix.mat', T_ref));
    save(name_iso, 'Mat_prof');

end
