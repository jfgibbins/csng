BEGIN;

CREATE SCHEMA IF NOT EXISTS api;

-- PostgREST's anonymous role is normally provisioned with the API service.
-- Create it as a no-login role when bootstrapping a completely new database.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'web_anon') THEN
        CREATE ROLE web_anon NOLOGIN;
    END IF;
END;
$$;

CREATE OR REPLACE VIEW api.ct_id AS
SELECT hostname, container_id
FROM csng.containers;

CREATE OR REPLACE VIEW api.ct_os AS
SELECT os.os, os.version, os.build, c.hostname
FROM csng.containers c
JOIN csng.operating_systems os ON os.id = c.operating_system_id;

CREATE OR REPLACE VIEW api.ct_resources AS
SELECT rp.cores, rp.memory, rp.disk, c.hostname
FROM csng.containers c
JOIN csng.resource_profiles rp ON rp.profile_id = c.profile_id;

CREATE OR REPLACE VIEW api.ct_tags AS
SELECT hostname, tag
FROM csng.container_tags;

CREATE OR REPLACE VIEW api.ct_network AS
SELECT n.bridge, c.ip AS address, n.gateway, n.vlan, c.interface, c.hostname
FROM csng.containers c
JOIN csng.networks n ON n.network_id = c.network_id
WHERE c.network_id IS NOT NULL;

CREATE OR REPLACE VIEW api.ct_storage AS
SELECT hostname, jsonb_build_array(storage_id, template_id) AS storage_args
FROM csng.containers
WHERE storage_id IS NOT NULL AND template_id IS NOT NULL;

CREATE OR REPLACE VIEW api.ct_appdata_mounts AS
SELECT c.hostname, am.dataset, am.username, am.purpose, am.destination
FROM csng.containers c
JOIN csng.container_components cc ON cc.hostname = c.hostname
JOIN csng.component_users cu ON cu.component = cc.component
JOIN csng.appdata_mounts am ON am.username = cu.username
JOIN csng.components component ON component.component = cc.component
WHERE component.enabled AND am.enabled;

CREATE OR REPLACE VIEW api.ct_directories AS
SELECT source, destination, read_only
FROM csng.directories
WHERE enabled;

CREATE OR REPLACE VIEW api.ct_groups AS
SELECT DISTINCT cc.hostname, g.groupname, g.gid, g.description
FROM csng.container_components cc
JOIN csng.components c ON c.component = cc.component
JOIN csng.component_users cu ON cu.component = cc.component
JOIN csng.users u ON u.username = cu.username
JOIN csng.user_groups ug ON ug.username = u.username
JOIN csng.groups g ON g.groupname = ug.groupname
WHERE c.enabled AND u.enabled AND g.enabled;

CREATE OR REPLACE VIEW api.ct_accounts AS
SELECT DISTINCT cc.hostname, u.username, u.uid, u.description, u.email, u.home, u.login, u.admin
FROM csng.container_components cc
JOIN csng.components c ON c.component = cc.component
JOIN csng.component_users cu ON cu.component = cc.component
JOIN csng.users u ON u.username = cu.username
WHERE c.enabled AND u.enabled;

CREATE OR REPLACE VIEW api.ct_admins AS
SELECT username, uid, description
FROM csng.users
WHERE admin = true AND enabled = true;

CREATE OR REPLACE VIEW api.ct_user_groups AS
SELECT DISTINCT cc.hostname, ug.username, ug.groupname
FROM csng.container_components cc
JOIN csng.components c ON c.component = cc.component
JOIN csng.component_users cu ON cu.component = cc.component
JOIN csng.users u ON u.username = cu.username
JOIN csng.user_groups ug ON ug.username = u.username
JOIN csng.groups g ON g.groupname = ug.groupname
WHERE c.enabled AND u.enabled AND g.enabled;

CREATE OR REPLACE VIEW api.ct_apps AS
SELECT cc.hostname, cc.component
FROM csng.container_components cc
JOIN csng.components c ON c.component = cc.component
WHERE c.enabled;

GRANT USAGE ON SCHEMA api TO web_anon;
GRANT SELECT ON ALL TABLES IN SCHEMA api TO web_anon;

COMMIT;

NOTIFY pgrst, 'reload schema';
