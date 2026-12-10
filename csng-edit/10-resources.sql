BEGIN;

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

INSERT INTO csng.resource_profiles
    (profile_id, name, description, cores, memory, disk)
VALUES
    ('nano',     'Spark',    'Minimal workloads',           1, 1,  4),
    ('micro',    'Ember',    'Lightweight workloads',       1, 2,  8),
    ('standard', 'Atlas',    'General-purpose workloads',   2, 4, 16),
    ('advanced', 'Titan',   'Compute-intensive workloads', 3, 6, 24),
    ('extreme',  'Colossus','Heavy workloads',              4, 8, 32)
ON CONFLICT (profile_id) DO UPDATE
SET name = EXCLUDED.name,
    description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk;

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

INSERT INTO csng.tags (tag, description)
VALUES
    ('infra', 'Infrastructure services'),
    ('htpc-1a-request', 'Request services'),
    ('htpc-1b-index', 'Indexer services'),
    ('htpc-1c-mediamanager', 'Media management services'),
    ('htpc-1d-download', 'Download services'),
    ('htpc-2a-preprocess', 'Pre-processing services'),
    ('htpc-2b-process', 'Processing services'),
    ('htpc-2c-postprocess', 'Post-processing services'),
    ('htpc-3a-library', 'Media library services'),
    ('htpc-3b-mediaserver', 'Media server services')
ON CONFLICT (tag) DO UPDATE
SET description = EXCLUDED.description;

COMMIT;
