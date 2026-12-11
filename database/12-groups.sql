BEGIN;

INSERT INTO csng.groups (groupname, gid, description, enabled)
VALUES
    ('media', 1200, 'Media library access group', true)
ON CONFLICT (groupname) DO UPDATE
SET gid = EXCLUDED.gid,
    description = EXCLUDED.description,
    enabled = EXCLUDED.enabled;

INSERT INTO csng.user_groups (username, groupname)
VALUES
    ('seerr', 'media')
ON CONFLICT (username, groupname) DO NOTHING;

COMMIT;
