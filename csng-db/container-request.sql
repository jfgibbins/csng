BEGIN;

-- =========================================================
-- CONTAINER
-- =========================================================

-- Supply the actual CTID and IP before running this script.
-- The IP may be NULL until assigned.

INSERT INTO csng.containers (
    hostname,
    container_id,
    description,
    operating_system_id,
    profile_id,
    network_id,
    storage_id,
    template_id,
    ip,
    interface,
    unprivileged
)
VALUES (
    'request',
    511,
    'Media request services',
    (
        SELECT id
        FROM csng.operating_systems
        WHERE os = 'ubuntu'
          AND version = 'latest'
          AND build = 'gold'
    ),
    'standard',
    'default',
    'guest-lxc',
    'images',
    '10.0.5.11'::inet,
    'eth0',
    true
)
ON CONFLICT (hostname) DO UPDATE SET
    container_id = EXCLUDED.container_id,
    description = EXCLUDED.description,
    operating_system_id = EXCLUDED.operating_system_id,
    profile_id = EXCLUDED.profile_id,
    network_id = EXCLUDED.network_id,
    storage_id = EXCLUDED.storage_id,
    template_id = EXCLUDED.template_id,
    ip = EXCLUDED.ip,
    interface = EXCLUDED.interface,
    unprivileged = EXCLUDED.unprivileged;

-- =========================================================
-- CONTAINER TAGS
-- =========================================================

INSERT INTO csng.container_tags (hostname, tag)
VALUES
    ('request', 'htpc-1a-request')
ON CONFLICT DO NOTHING;


-- =========================================================
-- INSTALLED COMPONENTS
-- =========================================================

INSERT INTO csng.container_components (hostname, component)
VALUES
    ('request', 'seerr'),
    ('request', 'listsync'),
    ('request', 'suggestarr')
ON CONFLICT DO NOTHING;

COMMIT;
