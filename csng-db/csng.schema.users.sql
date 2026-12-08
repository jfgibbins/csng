BEGIN;

-- =========================================================
-- USERS
-- =========================================================

-- Administrator account
INSERT INTO csng.users (
    username, uid, description, home, shell, login
)
VALUES (
    'jfgibbins', 1000, 'Administrator user account', '/home/jfgibbins', '/bin/bash', true
)
ON CONFLICT (username) DO UPDATE SET
    uid = EXCLUDED.uid,
    description = EXCLUDED.description,
    home = EXCLUDED.home,
    shell = EXCLUDED.shell,
    login = EXCLUDED.login;

-- Service account w/home
INSERT INTO csng.users (
    username, uid, description, home
)
VALUES (
)
ON CONFLICT (username) DO UPDATE SET
    uid = EXCLUDED.uid,
    description = EXCLUDED.description,
    home = EXCLUDED.home;

-- Service accounts
INSERT INTO csng.users (
    username, uid, description
)
VALUES
    ('apt-cacher-ng', 1203, 'apt-cacher-ng cache daemon'),
    ('apt-cacher-ultra', 1204, 'apt-cacher-ultra cache daemon'),
    ('autobrr', 1231, 'Autobrr service account'),
    ('bazarr', 1238, 'Bazarr service account'),
    ('bitmagnet', 1236, 'bitmagnet service account'),
    ('byparr', 1232, 'Byparr service account'),
    ('calibre', 1282, 'Calibre content server'),
    ('deluge', 1243, 'Deluge service account'),
    ('dispatcharr', 1253, 'Dispatcharr service account'),
    ('ersatztv', 1251, 'ErsatzTV service account'),
    ('homarr', 1291, 'Homarr service account'),
    ('jackett', 1233, 'Jackett service account'),
    ('lidarr', 1223, 'Lidarr music management service'),
    ('listenarr', 1239, 'Listenarr service account'),
    ('listsync', 1206, 'ListSync synchronization service'),
    ('nntmux', 1237, 'NNTmux service account'),
    ('nzbfast', 1242, 'nzbFast Usenet download service'),
    ('nzbhydra2', 1234, 'NZBHydra2 service account'),
    ('pieria', 1283, 'Pieria art display service'),
    ('plex', 900, 'Plex Media Server'),
    ('prowlarr', 1235, 'Prowlarr service account'),
    ('qbittorrent', 1244, 'qBittorrent service account'),
    ('radarr', 1208, 'Radarr movie management service'),
    ('sabnzbd', 1241, 'SABnzbd download service'),
    ('seerr', 1205, 'Seerr media request service'),
    ('sonarr', 1209, 'Sonarr TV management service'),
    ('sportarr', 1224, 'Sportarr sports media management service'),
    ('spottarr', 1613, 'Spottarr indexer service'),
    ('suggestarr', 1207, 'SuggestArr service'),
    ('tunarr', 1252, 'Tunarr service account'),
    ('whisparr', 1225, 'Whisparr v2 media management service'),
    ('whisparr-eros', 1226, 'Whisparr Eros media management service')
ON CONFLICT (username) DO UPDATE SET
    uid = EXCLUDED.uid,
    description = EXCLUDED.description;


-- =========================================================
-- GROUPS
-- =========================================================

INSERT INTO csng.groups (
    groupname,
    gid,
    description
)
VALUES
    ('media', 1200, 'Media library access group')
ON CONFLICT (groupname) DO UPDATE SET
    gid = EXCLUDED.gid,
    description = EXCLUDED.description;

COMMIT;
