-- =========================================================
-- SERVICE USERS
-- =========================================================

INSERT INTO csng.users (username, uid, description)
VALUES
    ('radarr',       1221, 'Radarr movie management service'),
    ('sonarr',       1222, 'Sonarr TV management service'),
    ('sportarr',     1223, 'Sportarr sports media management service'),
    ('whisparr',     1224, 'Whisparr v2 media management service'),
    ('whisparr-eros',1225, 'Whisparr Eros media management service'),
    ('lidarr',       1228, 'Lidarr music management service'),
    ('listenarr',    1229, 'Listenarr service account')
ON CONFLICT (username) DO UPDATE SET
    uid = EXCLUDED.uid,
    description = EXCLUDED.description;


-- =========================================================
-- COMPONENTS
-- =========================================================

INSERT INTO csng.components (component, description, cores, memory, disk)
VALUES
    ('radarr',       'Radarr movie management service',       2, 4, 8),
    ('sonarr',       'Sonarr TV management service',          2, 4, 8),
    ('sportarr',     'Sportarr sports media management service', 2, 4, 8),
    ('whisparr',     'Whisparr v2 media management service',  2, 4, 8),
    ('whisparr-eros','Whisparr Eros media management service',2, 4, 8),
    ('lidarr',       'Lidarr music management service',       2, 4, 8),
    ('listenarr',    'Listenarr service account',              2, 4, 8)
ON CONFLICT (component) DO UPDATE SET
    description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk;


-- =========================================================
-- COMPONENT USERS
-- =========================================================

INSERT INTO csng.component_users (component, username)
VALUES
    ('radarr',        'radarr'),
    ('sonarr',        'sonarr'),
    ('sportarr',      'sportarr'),
    ('whisparr',      'whisparr'),
    ('whisparr-eros', 'whisparr-eros'),
    ('lidarr',        'lidarr'),
    ('listenarr',     'listenarr')
ON CONFLICT (component, username) DO NOTHING;


-- =========================================================
-- APPDATA MOUNTS
-- =========================================================

INSERT INTO csng.appdata_mounts (
    dataset,
    username,
    purpose,
    destination
)
VALUES
    ('guest',   'radarr',        'config', '/var/lib/radarr'),
    ('guest',   'sonarr',        'config', '/var/lib/sonarr'),
    ('guest', 'sportarr',      'data',   '/opt/sportarr-data'),
    ('guest',   'whisparr',      'config', '/var/lib/whisparr'),
    ('guest',   'whisparr-eros', 'config', '/var/lib/whisparr-eros'),
    ('guest',   'lidarr',        'config', '/var/lib/lidarr'),
    ('guest',   'listenarr',     'config', '/opt/listenarr_data')
ON CONFLICT (destination) DO UPDATE SET
    dataset = EXCLUDED.dataset,
    username = EXCLUDED.username,
    purpose = EXCLUDED.purpose;
