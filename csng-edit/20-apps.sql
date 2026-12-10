BEGIN;

-- Application catalog
INSERT INTO csng.components (component, description, cores, memory, disk, enabled)
VALUES
    ('postgres', 'PostgreSQL relational database server', 2, 4, 8, true),
    ('listsync', 'List synchronization service', 1, 2, 8, true),
    ('seerr', 'Media discovery and request management', 1, 2, 8, true),
    ('suggestarr', 'Media recommendation and discovery service', 1, 2, 8, true),
    ('autobrr', 'Real-time torrent release monitoring and download automation', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('bitMagnet', 'BitTorrent DHT crawler, indexer, and search engine', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('byparr', 'Anti-bot challenge-solving proxy for indexers and web services', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('jackett', 'Torrent tracker search proxy and indexer API', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('ntpMux', 'NTP time synchronization and server multiplexing', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('NzbHydra2', 'Usenet and torrent indexer meta-search', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('prowlarr', 'Usenet and torrent indexer management and synchronization', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('spottarr', 'Spotnet indexer providing Newznab search for *arr applications', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('lidarr', 'Music collection management and download automation', 2, 4, 8, true),
    ('listenarr', 'Audiobook collection management and download automation', 2, 4, 8, true),
    ('radarr', 'Movie collection management and download automation', 2, 4, 8, true),
    ('sonarr', 'TV series collection management and download automation', 2, 4, 8, true),
    ('sportarr', 'Sports media collection management and download automation', 2, 4, 8, true),
    ('whisparr', 'Adult video collection management and download automation', 2, 4, 8, true),
    ('whisparr-eros', 'Adult video collection management and download automation', 2, 4, 8, true),
    ('deluge', 'BitTorrent download client', 2, 4, 8, true),
    ('nzbFast', 'Usenet download client', 2, 4, 8, true),
    ('qbittorrent', 'BitTorrent download client', 2, 4, 8, true),
    ('sabnzbd', 'Usenet download client', 2, 4, 8, true),
    ('pieria', 'Self-hosted digital art curation and display server', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('plex', 'Media server for organizing and streaming personal media libraries', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('freeipa', 'Centralized identity, authentication, and directory management', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('samba', 'SMB/CIFS file and printer sharing server', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('bind9', 'Authoritative and recursive DNS server', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('haproxy', 'High-availability load balancer and reverse proxy', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('haproxy-openmanage', 'HAProxy configuration and management interface', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('kea', 'DHCP server for dynamic IP address allocation', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('technitium-dns', 'DNS server with authoritative, recursive, and forwarding capabilities', DEFAULT, DEFAULT, DEFAULT, DEFAULT),
    ('apt-cacher-ng', 'APT package download cache and proxy', 1, 2, 8, true),
    ('apt-cacher-ultra', 'APT package download cache and proxy', 1, 2, 8, true),
    ('gitlab', 'Self-hosted DevOps platform for source control, CI/CD, and project management', DEFAULT, DEFAULT, DEFAULT, DEFAULT)
ON CONFLICT (component) DO UPDATE
SET description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk,
    enabled = EXCLUDED.enabled;

-- Each app's required Linux account
INSERT INTO csng.component_users (component, username)
VALUES
    ('postgres', 'postgres'),
    ('listsync', 'listsync'),
    ('seerr', 'seerr'),
    ('suggestarr', 'suggestarr'),
    ('lidarr', 'lidarr'),
    ('listenarr', 'listenarr'),
    ('radarr', 'radarr'),
    ('sonarr', 'sonarr'),
    ('sportarr', 'sportarr'),
    ('whisparr', 'whisparr'),
    ('whisparr-eros', 'whisparr-eros'),
    ('deluge', 'deluge'),
    ('nzbFast', 'nzbfast'),
    ('qbittorrent', 'qbittorrent'),
    ('sabnzbd', 'sabnzbd'),
    ('apt-cacher-ng', 'apt-cacher-ng'),
    ('apt-cacher-ultra', 'apt-cacher-ultra')
ON CONFLICT (component, username) DO NOTHING;

-- Persistent appdata requirements
INSERT INTO csng.appdata_mounts (dataset, username, purpose, destination)
VALUES
    ('guest', 'postgres', 'config', '/etc/postgresql'),    ('storage', 'postgres', 'data', '/var/lib/postgresql'),    ('guest', 'postgres', 'logs', '/var/log/postgresql'),
    ('storage', 'listsync', 'data', '/opt/listsync/data'),    ('perf', 'listsync', 'cache', '/opt/listsync/data/images'),
    ('guest', 'seerr', 'config', '/etc/seerr'),    ('storage', 'seerr', 'data', '/opt/seerr/config'),    ('perf', 'seerr', 'cache', '/opt/seerr/config/cache'),    ('guest', 'seerr', 'logs', '/opt/seerr/config/logs'),
    ('guest', 'suggestarr', 'config', '/opt/suggestarr/config/config_files'),    ('storage', 'suggestarr', 'data', '/opt/suggestarr_data'),
    ('guest', 'lidarr', 'config', '/var/lib/lidarr'),    ('perf', 'lidarr', 'cache', '/var/lib/lidarr/MediaCover'),    ('guest', 'lidarr', 'logs', '/var/lib/lidarr/logs'),
    ('guest', 'listenarr', 'config', '/opt/listenarr'),    ('guest', 'listenarr', 'data', '/opt/listenarr/database'),    ('perf', 'listenarr', 'cache', '/opt/listenarr/cache'),    ('guest', 'listenarr', 'logs', '/opt/listenarr/logs'),
    ('guest', 'radarr', 'config', '/var/lib/radarr'),    ('perf', 'radarr', 'cache', '/var/lib/radarr/MediaCover'),    ('guest', 'radarr', 'logs', '/var/lib/radarr/logs'),
    ('guest', 'sonarr', 'config', '/var/lib/sonarr'),    ('perf', 'sonarr', 'cache', '/var/lib/sonarr/MediaCover'),    ('guest', 'sonarr', 'logs', '/var/lib/sonarr/logs'),
    ('guest', 'sportarr', 'config', '/opt/sportarr'),    ('guest', 'sportarr', 'logs', '/opt/sportarr/logs'),
    ('guest', 'whisparr', 'config', '/var/lib/whisparr'),    ('perf', 'whisparr', 'cache', '/var/lib/whisparr/MediaCover'),    ('guest', 'whisparr', 'logs', '/var/lib/whisparr/logs'),
    ('guest', 'whisparr-eros', 'config', '/var/lib/whisparr-eros'),    ('perf', 'whisparr-eros', 'cache', '/var/lib/whisparr-eros/MediaCover'),    ('guest', 'whisparr-eros', 'logs', '/var/lib/whisparr-eros/logs'),
    ('guest', 'deluge', 'config', '/var/lib/deluge/.config/deluge'),    ('guest', 'deluge', 'logs', '/var/log/deluge'),
    ('guest', 'nzbfast', 'config', '/var/lib/nzbfast'),    ('storage', 'nzbfast', 'data', '/storage/data'),
    ('guest', 'qbittorrent', 'config', '/var/lib/qBittorrent'),    ('guest', 'qbittorrent', 'data', '~/.local/share/qBittorrent'),
    ('guest', 'sabnzbd', 'config', '~/.sabnzbd'),
    ('guest', 'apt-cacher-ng', 'config', '/etc/apt-cacher-ng'),    ('storage', 'apt-cacher-ng', 'data', '/var/cache/apt-cacher-ng'),    ('guest', 'apt-cacher-ng', 'logs', '/var/log/apt-cacher-ng'),
    ('guest', 'apt-cacher-ultra', 'config', '/etc/apt-cacher-ultra'),    ('storage', 'apt-cacher-ultra', 'data', '/var/cache/apt-cacher-ultra')
ON CONFLICT (destination) DO UPDATE
SET dataset = EXCLUDED.dataset,
    username = EXCLUDED.username,
    purpose = EXCLUDED.purpose;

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

COMMIT;
