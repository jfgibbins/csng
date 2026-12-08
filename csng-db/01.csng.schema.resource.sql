BEGIN;

CREATE SCHEMA IF NOT EXISTS csng;

-- =========================================================
-- OPERATING SYSTEMS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.operating_systems (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    os              text NOT NULL,
    build           text NOT NULL DEFAULT '',
    version         text NOT NULL DEFAULT 'latest',
    description     text,
    enabled         boolean NOT NULL DEFAULT true,
    UNIQUE (os, version, build)
);

INSERT INTO csng.operating_systems (os, version, build, description)
VALUES
    ('ubuntu', '24.04', '', 'Ubuntu 24.04 original image'),
    ('ubuntu', '24.04', 'gold', 'Ubuntu 24.04 gold image'),
    ('ubuntu', '26.04', '', 'Ubuntu 26.04 original image'),
    ('ubuntu', '26.04', 'gold', 'Ubuntu 26.04 gold image'),
    ('ubuntu', 'latest', '', 'Ubuntu latest original image'),
    ('ubuntu', 'latest', 'gold', 'Ubuntu latest gold image'),
    ('debian', '12', '', 'Debian 12 original image'),
    ('debian', '13', '', 'Debian 13 original image'),
    ('debian', 'latest', '', 'Debian latest original image')
ON CONFLICT (os, version, build) DO UPDATE
SET description = EXCLUDED.description;

DELETE FROM csng.operating_systems
WHERE (os, version, build) NOT IN (
    VALUES
        ('ubuntu', '24.04', ''),
        ('ubuntu', '24.04', 'gold'),
        ('ubuntu', '26.04', ''),
        ('ubuntu', '26.04', 'gold'),
        ('ubuntu', 'latest', ''),
        ('ubuntu', 'latest', 'gold'),
        ('debian', '12', ''),
        ('debian', '13', ''),
        ('debian', 'latest', '')
);

-- =========================================================
-- PROXMOX STORAGE
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.storage (
    storage_id      text PRIMARY KEY,
    description     text,
    content         text[] NOT NULL,
    enabled         boolean NOT NULL DEFAULT true
);

INSERT INTO csng.storage (storage_id, description, content)
VALUES
    ('guest-vm',  'Guest VM storage',        ARRAY['images']),
    ('guest-lxc', 'Guest container storage', ARRAY['rootdir']),
    ('images',    'ISO and template storage', ARRAY['vztmpl', 'iso']),
    ('local',     'Local Proxmox storage',   ARRAY['snippets', 'backup']),
    ('perf-lxc',  'Performance LXC storage', ARRAY['rootdir'])
ON CONFLICT (storage_id) DO UPDATE
SET description = EXCLUDED.description,
    content = EXCLUDED.content;

DELETE FROM csng.storage
WHERE storage_id NOT IN ('guest-vm', 'guest-lxc', 'images', 'local', 'perf-lxc');

-- =========================================================
-- ZFS DATASETS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.zfs_datasets (
    dataset         text PRIMARY KEY,
    description     text,
    mountpoint      text NOT NULL UNIQUE,
    storage_class   text NOT NULL,
    purpose         text,
    enabled         boolean NOT NULL DEFAULT true
);

INSERT INTO csng.zfs_datasets
    (dataset, description, mountpoint, storage_class, purpose)
VALUES
    ('guest', 'Regular storage', '/guest', 'standard', 'virtual machines and containers'),
    ('storage', 'Large capacity storage', '/storage', 'bulk', 'general data'),
    ('perf', 'High I/O storage', '/perf', 'ssd', 'application data')
ON CONFLICT (dataset) DO UPDATE
SET description = EXCLUDED.description,
    mountpoint = EXCLUDED.mountpoint,
    storage_class = EXCLUDED.storage_class,
    purpose = EXCLUDED.purpose;

DELETE FROM csng.zfs_datasets
WHERE dataset NOT IN ('guest', 'storage', 'perf');

-- =========================================================
-- RESOURCE PROFILES
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.resource_profiles (
    profile_id      text PRIMARY KEY,
    name            text NOT NULL UNIQUE,
    description     text,
    cores           integer NOT NULL CHECK (cores > 0),
    memory          integer NOT NULL CHECK (memory > 0),
    disk            integer NOT NULL CHECK (disk > 0),
    enabled         boolean NOT NULL DEFAULT true
);

INSERT INTO csng.resource_profiles
    (profile_id, name, description, cores, memory, disk)
VALUES
    ('nano',     'Spark',    'Minimal workloads',           1, 1024,  4),
    ('micro',    'Ember',    'Lightweight workloads',       2, 2048,  8),
    ('standard', 'Atlas',    'General-purpose workloads',   4, 4096, 16),
    ('advanced', 'Titan',    'Compute-intensive workloads', 6, 6144, 24),
    ('extreme',  'Colossus', 'Heavy workloads',             8, 8192, 32)
ON CONFLICT (profile_id) DO UPDATE
SET name = EXCLUDED.name,
    description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk;

DELETE FROM csng.resource_profiles
WHERE profile_id NOT IN ('nano', 'micro', 'standard', 'advanced', 'extreme');

-- =========================================================
-- NETWORKS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.networks (
    network_id      text PRIMARY KEY,
    description     text,
    bridge          text NOT NULL,
    subnet          cidr NOT NULL,
    gateway         inet,
    vlan            integer,
    dns             inet[] NOT NULL DEFAULT '{}',
    enabled         boolean NOT NULL DEFAULT true
);

INSERT INTO csng.networks
    (network_id, description, bridge, subnet, gateway, vlan, dns)
VALUES
    ('default', 'Default container network', 'vmbr0',
     '10.0.0.0/8', '10.0.0.1', NULL, ARRAY['10.0.1.1']::inet[])
ON CONFLICT (network_id) DO UPDATE
SET description = EXCLUDED.description,
    bridge = EXCLUDED.bridge,
    subnet = EXCLUDED.subnet,
    gateway = EXCLUDED.gateway,
    vlan = EXCLUDED.vlan,
    dns = EXCLUDED.dns;

DELETE FROM csng.networks
WHERE network_id NOT IN ('default');

-- =========================================================
-- TAGS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.tags (
    tag             text PRIMARY KEY,
    description     text,
    enabled         boolean NOT NULL DEFAULT true
);

INSERT INTO csng.tags (tag, description)
VALUES
    ('htpc-1a-request', 'Request services'),
    ('htpc-1b-indexer', 'Indexer services'),
    ('htpc-1c-mediamanager', 'Media management services'),
    ('htpc-1d-download', 'Download services'),
    ('htpc-2a-preprocess', 'Pre-processing services'),
    ('htpc-2b-process', 'Processing services'),
    ('htpc-2c-postprocess', 'Post-processing services'),
    ('htpc-3a-library', 'Media library services'),
    ('htpc-3b-mediaserver', 'Media server services')
ON CONFLICT (tag) DO UPDATE
SET description = EXCLUDED.description;

DELETE FROM csng.tags
WHERE tag NOT IN (
    'htpc-1a-request', 'htpc-1b-indexer', 'htpc-1c-mediamanager',
    'htpc-1d-download', 'htpc-2a-preprocess', 'htpc-2b-process',
    'htpc-2c-postprocess', 'htpc-3a-library', 'htpc-3b-mediaserver'
);

COMMIT;
