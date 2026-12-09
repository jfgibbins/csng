BEGIN;

INSERT INTO csng.users (username, uid, description, email, home, login, admin, enabled)
VALUES
    ('jfgibbins',        1000, 'Administrator user account',               NULL, true,  true,  true,  true),
    ('plex',              900, 'Plex Media Server',                        NULL, false, false, false, true),
    ('seerr',            1205, 'Seerr media request service',               NULL, false, false, false, true),
    ('listsync',         1206, 'ListSync synchronization service',          NULL, false, false, false, true),
    ('suggestarr',       1207, 'SuggestArr service',                         NULL, false, false, false, true),
    ('apt-cacher-ng',    1203, 'apt-cacher-ng cache daemon',                 NULL, false, false, false, true),
    ('apt-cacher-ultra', 1204, 'apt-cacher-ultra cache daemon',              NULL, false, false, false, true),
    ('radarr',           1221, 'Radarr movie management service',            NULL, false, false, false, true),
    ('sonarr',           1222, 'Sonarr TV management service',               NULL, false, false, false, true),
    ('sportarr',         1223, 'Sportarr sports media management service',   NULL, false, false, false, true),
    ('whisparr',         1224, 'Whisparr v2 media management service',       NULL, false, false, false, true),
    ('whisparr-eros',    1225, 'Whisparr Eros media management service',     NULL, false, false, false, true),
    ('lidarr',           1228, 'Lidarr music management service',            NULL, false, false, false, true),
    ('listenarr',        1229, 'Listenarr service account',                  NULL, false, false, false, true),
    ('autobrr',          1231, 'Autobrr service account',                    NULL, false, false, false, true),
    ('byparr',           1232, 'Byparr service account',                     NULL, false, false, false, true),
    ('jackett',          1233, 'Jackett service account',                    NULL, false, false, false, true),
    ('nzbhydra2',        1234, 'NZBHydra2 service account',                 NULL, false, false, false, true),
    ('prowlarr',         1235, 'Prowlarr service account',                   NULL, false, false, false, true),
    ('bitmagnet',        1236, 'bitmagnet service account',                  NULL, false, false, false, true),
    ('nntmux',           1237, 'NNTmux service account',                     NULL, false, false, false, true),
    ('bazarr',           1238, 'Bazarr service account',                     NULL, false, false, false, true),
    ('sabnzbd',          1241, 'SABnzbd download service',                   NULL, false, false, false, true),
    ('nzbfast',          1242, 'nzbFast Usenet download service',            NULL, false, false, false, true),
    ('deluge',           1243, 'Deluge service account',                     NULL, false, false, false, true),
    ('qbittorrent',      1244, 'qBittorrent service account',                NULL, false, false, false, true),
    ('ersatztv',         1251, 'ErsatzTV service account',                    NULL, false, false, false, true),
    ('tunarr',           1252, 'Tunarr service account',                     NULL, false, false, false, true),
    ('dispatcharr',      1253, 'Dispatcharr service account',                 NULL, false, false, false, true),
    ('spottarr',         1613, 'Spottarr indexer service',                   NULL, false, false, false, true),
    ('calibre',          1282, 'Calibre content server',                     NULL, false, false, false, true),
    ('pieria',           1283, 'Pieria art display service',                 NULL, false, false, false, true),
    ('homarr',           1291, 'Homarr service account',                     NULL, false, false, false, true)
ON CONFLICT (username) DO UPDATE
SET uid = EXCLUDED.uid,
    description = EXCLUDED.description,
    email = EXCLUDED.email,
    home = EXCLUDED.home,
    login = EXCLUDED.login,
    admin = EXCLUDED.admin,
    enabled = EXCLUDED.enabled;

COMMIT;
