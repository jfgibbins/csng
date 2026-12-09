BEGIN;

-- Shared installable software catalog
INSERT INTO csng.packages (package, description, version, enabled)
VALUES
    ('nodejs', 'Node.js JavaScript runtime', '22', true),
    ('pnpm',   'Node.js package manager', '10.24.0', true),
    ('uv',     'Python package and environment manager', NULL, true)
ON CONFLICT (package) DO UPDATE
SET description = EXCLUDED.description,
    version = EXCLUDED.version,
    enabled = EXCLUDED.enabled;

-- Application catalog
INSERT INTO csng.components (component, description, cores, memory, disk, enabled)
VALUES
    ('seerr',         'Seerr media request management',              1, 2, 4, true),
    ('listsync',      'ListSync service',                            1, 2, 4, true),
    ('suggestarr',    'SuggestArr service',                          1, 2, 4, true),
    ('radarr',        'Radarr movie management service',             2, 4, 8, true),
    ('sonarr',        'Sonarr TV management service',                2, 4, 8, true),
    ('sportarr',      'Sportarr sports media management service',    2, 4, 8, true),
    ('whisparr',      'Whisparr v2 media management service',        2, 4, 8, true),
    ('whisparr-eros', 'Whisparr Eros media management service',      2, 4, 8, true),
    ('lidarr',        'Lidarr music management service',             2, 4, 8, true),
    ('listenarr',     'Listenarr service account',                   2, 4, 8, true)
ON CONFLICT (component) DO UPDATE
SET description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk,
    enabled = EXCLUDED.enabled;

-- Each app's required Linux account
INSERT INTO csng.component_users (component, username)
VALUES
    ('seerr', 'seerr'),
    ('listsync', 'listsync'),
    ('suggestarr', 'suggestarr'),
    ('radarr', 'radarr'),
    ('sonarr', 'sonarr'),
    ('sportarr', 'sportarr'),
    ('whisparr', 'whisparr'),
    ('whisparr-eros', 'whisparr-eros'),
    ('lidarr', 'lidarr'),
    ('listenarr', 'listenarr')
ON CONFLICT (component, username) DO NOTHING;

-- Package requirements by app
INSERT INTO csng.package_components (package, component)
VALUES
    ('nodejs', 'seerr'),
    ('pnpm', 'seerr'),
    ('nodejs', 'listsync'),
    ('uv', 'listsync'),
    ('nodejs', 'suggestarr'),
    ('uv', 'suggestarr')
ON CONFLICT (package, component) DO NOTHING;

-- Persistent appdata requirements
INSERT INTO csng.appdata_mounts (dataset, username, purpose, destination)
VALUES
    ('guest',   'seerr',         'config', '/etc/seerr'),
    ('storage', 'seerr',         'data',   '/opt/seerr/config'),
    ('storage', 'listsync',      'data',   '/opt/listsync/data'),
    ('storage', 'suggestarr',    'data',   '/opt/suggestarr_data'),
    ('guest',   'radarr',        'config', '/var/lib/radarr'),
    ('guest',   'sonarr',        'config', '/var/lib/sonarr'),
    ('guest',   'sportarr',      'data',   '/opt/sportarr-data'),
    ('guest',   'whisparr',      'config', '/var/lib/whisparr'),
    ('guest',   'whisparr-eros', 'config', '/var/lib/whisparr-eros'),
    ('guest',   'lidarr',        'config', '/var/lib/lidarr'),
    ('guest',   'listenarr',     'config', '/opt/listenarr_data')
ON CONFLICT (destination) DO UPDATE
SET dataset = EXCLUDED.dataset,
    username = EXCLUDED.username,
    purpose = EXCLUDED.purpose;

COMMIT;
