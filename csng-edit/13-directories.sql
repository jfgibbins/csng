BEGIN;

INSERT INTO csng.directories
    (source, destination, username, groupname, mode, read_only, backup, description, enabled)
VALUES
    ('/media', '/media', NULL, 'media', NULL, false, false, NULL, true)
ON CONFLICT (source, destination) DO UPDATE
SET username = EXCLUDED.username,
    groupname = EXCLUDED.groupname,
    mode = EXCLUDED.mode,
    read_only = EXCLUDED.read_only,
    backup = EXCLUDED.backup,
    description = EXCLUDED.description,
    enabled = EXCLUDED.enabled;

COMMIT;
