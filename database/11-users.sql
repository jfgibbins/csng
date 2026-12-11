BEGIN;

INSERT INTO csng.users (username, uid, description, email, home, login, admin, enabled)
VALUES
    ('jfgibbins', 1000, 'Administrator user account', 'a@b.com', true, true, true, DEFAULT),
    ('apt-cacher-ng', 1203, 'apt-cacher-ng cache daemon', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('apt-cacher-ultra', 1204, 'apt-cacher-ultra cache daemon', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('radarr', 1221, 'Radarr movie management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('sonarr', 1222, 'Sonarr TV management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('sportarr', 1223, 'Sportarr sports media management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('whisparr', 1224, 'Whisparr v2 media management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('whisparr-eros', 1225, 'Whisparr Eros media management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('lidarr', 1228, 'Lidarr music management service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('listenarr', 1229, 'Listenarr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('autobrr', 1231, 'Autobrr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('byparr', 1232, 'Byparr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('jackett', 1233, 'Jackett service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('nzbhydra2', 1234, 'NZBHydra2 service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('prowlarr', 1235, 'Prowlarr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('bitmagnet', 1236, 'bitmagnet service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('nntmux', 1237, 'NNTmux service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('bazarr', 1238, 'Bazarr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('sabnzbd', 1241, 'SABnzbd download service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('nzbfast', 1242, 'nzbFast Usenet download service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('deluge', 1243, 'Deluge service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('qbittorrent', 1244, 'qBittorrent service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('ersatztv', 1251, 'ErsatzTV service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('tunarr', 1252, 'Tunarr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('dispatcharr', 1253, 'Dispatcharr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('calibre', 1282, 'Calibre content server', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('pieria', 1283, 'Pieria art display service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('homarr', 1291, 'Homarr service account', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('plex', 1500, 'Plex Media Server', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('seerr', 1511, 'Seerr media request service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('listsync', 1512, 'ListSync synchronization service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('suggestarr', 1513, 'SuggestArr service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('spottarr', 1613, 'Spottarr indexer service', NULL, DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('postgres', 1100, 'Postrgres database service', NULL, true, DEFAULT, DEFAULT, DEFAULT)
ON CONFLICT (username) DO UPDATE
SET uid = EXCLUDED.uid,
    description = EXCLUDED.description,
    email = EXCLUDED.email,
    home = EXCLUDED.home,
    login = EXCLUDED.login,
    admin = EXCLUDED.admin,
    enabled = EXCLUDED.enabled;

COMMIT;
