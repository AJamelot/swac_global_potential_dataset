function distance = haversine(latlon1, latlon2)

%   HAVERSINE Compute great-circle distance between two geographic points.
%
%   distance = HAVERSINE(latlon1, latlon2)
%
%   Inputs:
%       latlon1 = [lat1, lon1] in degrees
%       latlon2 = [lat2, lon2] in degrees
%
%   Output:
%       distance = great-circle distance in meters
%
%   Formula:
%       Haversine formula on a spherical Earth.

    % Extract coordinates (degrees)
    lat1 = latlon1(1);
    lon1 = latlon1(2);
    lat2 = latlon2(1);
    lon2 = latlon2(2);

    % Earth radius (meters)
    R = 6371e3;

    % Convert to radians
    lat1 = deg2rad(lat1);
    lat2 = deg2rad(lat2);
    dlat = lat2 - lat1;
    dlon = deg2rad(lon2 - lon1);

    % Haversine formula
    a = sin(dlat/2).^2 + cos(lat1) .* cos(lat2) .* sin(dlon/2).^2;
    c = 2 * atan2(sqrt(a), sqrt(1 - a));

    distance = R * c;

end
