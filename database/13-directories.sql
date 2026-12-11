BEGIN;

INSERT INTO csng.directories
    (source, destination, username, groupname, read_only, description, enabled)
VALUES
    ('/media', '/media', NULL, 'media', false, NULL, true),
    ('/media/plex/movies', '/media/movies', 'plex', NULL, false, NULL, true),
    ('/media/plex/tv', '/media/tv', 'plex', NULL, false, NULL, true)
ON CONFLICT (source, destination) DO UPDATE
SET username = EXCLUDED.username,
    groupname = EXCLUDED.groupname,
    read_only = EXCLUDED.read_only,
    description = EXCLUDED.description,
    enabled = EXCLUDED.enabled;

COMMIT;
