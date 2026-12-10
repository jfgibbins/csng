BEGIN;

-- Container records use hostname as their stable key. container_id is the
-- externally assigned Proxmox CTID and must be unique in the environment.
INSERT INTO csng.containers (
    hostname, container_id, description, operating_system_id,
    profile_id, network_id, storage_id, template_id,
    ip, interface, unprivileged
)
VALUES
    ('apt-cacher-ng', 404, 'Apt-cacher-NG service', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.4.4', 'eth0', true),
    ('apt-cacher-ultra', 405, 'Apt-cacher-Ultra service', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.4.5', 'eth0', true),
    ('homarr', 1510, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.10', 'eth0', true),
    ('seerr', 1511, 'Media request services', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.11', 'eth0', true),
    ('listsync', 1512, 'Media request services', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.12', 'eth0', true),
    ('suggestarr', 1513, 'Media request services', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.13', 'eth0', true),
    ('prowlarr', 1521, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.21', 'eth0', true),
    ('jackett', 1522, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.22', 'eth0', true),
    ('bitmagnet', 1523, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.23', 'eth0', true),
    ('nzbhydra2', 1524, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.24', 'eth0', true),
    ('ntpmux', 1525, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.25', 'eth0', true),
    ('autobrr', 1526, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.26', 'eth0', true),
    ('proxarr', 1527, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.27', 'eth0', true),
    ('byparr', 1528, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.28', 'eth0', true),
    ('spotarr', 1529, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.29', 'eth0', true),
    ('scryer', 1530, 'Scryer', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.30', 'eth0', true),
    ('radarr', 1531, 'Radarr', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.31', 'eth0', true),
    ('sonarr', 1532, 'Sonarr', (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.32', 'eth0', true),
    ('sportarr', 1533, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.33', 'eth0', true),
    ('whisparr', 1534, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.34', 'eth0', true),
    ('whisparr-eros', 1535, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.35', 'eth0', true),
    ('lidarr', 1536, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.36', 'eth0', true),
    ('listenarr', 1537, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.37', 'eth0', true),
    ('weaver', 1540, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.40', 'eth0', true),
    ('sabnzbd', 1541, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.41', 'eth0', true),
    ('nzbfast', 1542, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.42', 'eth0', true),
    ('qbittorrent', 1543, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.43', 'eth0', true),
    ('deluge', 1544, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.44', 'eth0', true),
    ('tidarr', 1569, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.69', 'eth0', true),
    ('bazarr', 1579, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.79', 'eth0', true),
    ('pieria', 1589, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.89', 'eth0', true),
    ('plex', 1591, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.91', 'eth0', true),
    ('emby', 1592, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.92', 'eth0', true),
    ('jellyfin', 1593, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.93', 'eth0', true),
    ('calibre', 1594, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.94', 'eth0', true),
    ('dispatcharr', 1595, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.95', 'eth0', true),
    ('ersatztv', 1596, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.96', 'eth0', true),
    ('tunarr', 1597, NULL, (SELECT id FROM csng.operating_systems WHERE os = 'ubuntu' AND build = 'gold' AND version = 'latest'), 'standard', 'default', 'guest-lxc', 'images', '10.0.15.97', 'eth0', true)
ON CONFLICT (hostname) DO UPDATE
SET container_id = EXCLUDED.container_id,
    description = EXCLUDED.description,
    operating_system_id = EXCLUDED.operating_system_id,
    profile_id = EXCLUDED.profile_id,
    network_id = EXCLUDED.network_id,
    storage_id = EXCLUDED.storage_id,
    template_id = EXCLUDED.template_id,
    ip = EXCLUDED.ip,
    interface = EXCLUDED.interface,
    unprivileged = EXCLUDED.unprivileged;

INSERT INTO csng.container_tags (hostname, tag)
VALUES
    ('apt-cacher-ng', 'infra'),
    ('apt-cacher-ultra', 'infra'),
    ('seerr', 'htpc-1a-request'),
    ('listsync', 'htpc-1a-request'),
    ('suggestarr', 'htpc-1a-request'),
    ('prowlarr', 'htpc-1b-index'),
    ('jackett', 'htpc-1b-index'),
    ('bitmagnet', 'htpc-1b-index'),
    ('nzbhydra2', 'htpc-1b-index'),
    ('ntpmux', 'htpc-1b-index'),
    ('autobrr', 'htpc-1b-index'),
    ('proxarr', 'htpc-1b-index'),
    ('byparr', 'htpc-1b-index'),
    ('scryer', 'htpc-1c-mediamanager'),
    ('radarr', 'htpc-1c-mediamanager'),
    ('sonarr', 'htpc-1c-mediamanager'),
    ('sportarr', 'htpc-1c-mediamanager'),
    ('whisparr', 'htpc-1c-mediamanager'),
    ('whisparr-eros', 'htpc-1c-mediamanager'),
    ('lidarr', 'htpc-1c-mediamanager'),
    ('weaver', 'htpc-1d-download'),
    ('sabnzbd', 'htpc-1d-download'),
    ('nzbfast', 'htpc-1d-download'),
    ('qbittorrent', 'htpc-1d-download'),
    ('deluge', 'htpc-1d-download'),
    ('plex', 'htpc-3b-mediaserver'),
    ('emby', 'htpc-3b-mediaserver'),
    ('jellyfin', 'htpc-3b-mediaserver'),
    ('calibre', 'htpc-3b-mediaserver'),
    ('spotarr', 'htpc-1b-index'),
    ('pieria', 'htpc-3b-mediaserver'),
    ('listenarr', 'htpc-1c-mediamanager'),
    ('bazarr', 'htpc-2c-postprocess'),
    ('dispatcharr', 'htpc-3b-mediaserver'),
    ('ersatztv', 'htpc-3b-mediaserver'),
    ('tunarr', 'htpc-3b-mediaserver'),
    ('tidarr', 'htpc-2b-process')
ON CONFLICT (hostname, tag) DO NOTHING;

INSERT INTO csng.container_components (hostname, component)
VALUES
    ('apt-cacher-ng', 'apt-cacher-ng'),
    ('apt-cacher-ultra', 'apt-cacher-ultra'),
    ('seerr', 'seerr'),
    ('listsync', 'listsync'),
    ('suggestarr', 'suggestarr'),
    ('scryer', 'sonarr'),
    ('radarr', 'radarr'),
    ('sonarr', 'sonarr')
ON CONFLICT (hostname, component) DO NOTHING;

COMMIT;
