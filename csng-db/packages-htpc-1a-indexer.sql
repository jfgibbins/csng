-- =========================================================
-- SERVICE USERS
-- =========================================================

INSERT INTO csng.users (username, uid, description)
VALUES
    ('seerr',      1205, 'Seerr service account'),
    ('listsync',   1206, 'ListSync service account'),
    ('suggestarr', 1207, 'SuggestArr service account')
ON CONFLICT (username) DO UPDATE SET
    uid = EXCLUDED.uid,
    description = EXCLUDED.description;


-- =========================================================
-- GROUPS
-- =========================================================

INSERT INTO csng.groups (groupname, gid, description)
VALUES
    ('media', 1200, 'Shared media access group')
ON CONFLICT (groupname) DO UPDATE SET
    gid = EXCLUDED.gid,
    description = EXCLUDED.description;


-- =========================================================
-- COMPONENTS
-- =========================================================

INSERT INTO csng.components (component, description, cores, memory, disk)
VALUES
    ('seerr',      'Seerr media request management', 1, 2, 4),
    ('listsync',   'ListSync service',                1, 2, 4),
    ('suggestarr', 'SuggestArr service',              1, 2, 4)
ON CONFLICT (component) DO UPDATE SET
    description = EXCLUDED.description,
    cores = EXCLUDED.cores,
    memory = EXCLUDED.memory,
    disk = EXCLUDED.disk;


-- =========================================================
-- USER GROUP MEMBERSHIPS
-- =========================================================

INSERT INTO csng.user_groups (username, groupname)
VALUES
    ('seerr', 'media')
ON CONFLICT (username, groupname) DO NOTHING;


-- =========================================================
-- COMPONENT USERS
-- =========================================================

INSERT INTO csng.component_users (component, username)
VALUES
    ('seerr',      'seerr'),
    ('listsync',   'listsync'),
    ('suggestarr', 'suggestarr')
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
    ('guest',   'seerr',      'config', '/etc/seerr'),
    ('storage', 'seerr',      'data',   '/opt/seerr/config'),
    ('storage', 'listsync',   'data',   '/opt/listsync/data'),
    ('storage', 'suggestarr', 'data',   '/opt/suggestarr_data')
ON CONFLICT (destination) DO UPDATE SET
    dataset = EXCLUDED.dataset,
    username = EXCLUDED.username,
    purpose = EXCLUDED.purpose;

-- =========================================================
-- DIRECTORIES
-- =========================================================

INSERT INTO csng.directories (
    groupname,
    source,
    destination
)
VALUES
    ('media', '/media', '/media')
ON CONFLICT (source, destination) DO UPDATE SET
    groupname = EXCLUDED.groupname;


-- =========================================================
-- PACKAGES
-- =========================================================

INSERT INTO csng.packages (package, description, version)
VALUES
    ('nodejs', 'Node.js JavaScript runtime', '22'),
    ('pnpm',   'Node.js package manager',    '10.24.0'),
    ('uv',     'Python package and environment manager', NULL)
ON CONFLICT (package) DO UPDATE SET
    description = EXCLUDED.description,
    version = EXCLUDED.version;


-- =========================================================
-- PACKAGE COMPONENTS
-- =========================================================

INSERT INTO csng.package_components (package, component)
VALUES
    ('nodejs', 'seerr'),
    ('pnpm',   'seerr'),
    ('nodejs', 'listsync'),
    ('uv',     'listsync'),
    ('nodejs', 'suggestarr'),
    ('uv',     'suggestarr')
ON CONFLICT (package, component) DO NOTHING;
