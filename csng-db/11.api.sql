GRANT USAGE ON SCHEMA api TO web_anon;

-- GET /ct_os?hostname=eq.<hostname>
CREATE VIEW api.ct_os AS
SELECT
    os.os,
    os.version,
    os.build,
    c.hostname
FROM csng.containers c
JOIN csng.operating_systems os
    ON os.id = c.operating_system_id;

GRANT SELECT ON api.ct_os TO web_anon;
NOTIFY pgrst, 'reload schema';

-- GET /ct_resources?hostname=eq.<hostname>
CREATE OR REPLACE VIEW api.ct_resources AS
SELECT
    rp.cores,
    rp.memory,
    rp.disk,
    c.hostname
FROM csng.containers c
JOIN csng.resource_profiles rp
    ON rp.profile_id = c.profile_id;
GRANT SELECT ON api.ct_os TO web_anon;
NOTIFY pgrst, 'reload schema';

CREATE OR REPLACE VIEW api.ct_tags AS
SELECT
    hostname,
    tag
FROM csng.container_tags;
GRANT SELECT ON api.ct_tags TO web_anon;
NOTIFY pgrst, 'reload schema';

CREATE OR REPLACE VIEW api.ct_network AS
SELECT
    n.bridge,
    c.ip::text AS address,
    n.gateway,
    n.vlan,
    c.interface,
    c.hostname
FROM csng.containers c
JOIN csng.networks n
    ON n.network_id = c.network_id;
GRANT SELECT ON api.ct_network TO web_anon;
NOTIFY pgrst, 'reload schema';

CREATE VIEW api.ct_storage AS
SELECT
    c.hostname,
    jsonb_build_array(
        c.storage_id,
        c.template_id
    ) AS storage_args
FROM csng.containers c
WHERE c.storage_id IS NOT NULL
  AND c.template_id IS NOT NULL;
GRANT SELECT ON api.ct_storage TO web_anon;
NOTIFY pgrst, 'reload schema';


CREATE OR REPLACE FUNCTION csng.normalize_container_ip()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    prefix integer;
BEGIN
    IF NEW.ip IS NULL THEN
        RETURN NEW;
    END IF;

    SELECT masklen(subnet)
    INTO prefix
    FROM csng.networks
    WHERE network_id = NEW.network_id;

    IF prefix IS NOT NULL THEN
        NEW.ip := set_masklen(NEW.ip, prefix);
    END IF;

    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS normalize_container_ip ON csng.containers;
CREATE TRIGGER normalize_container_ip
BEFORE INSERT OR UPDATE OF ip, network_id
ON csng.containers
FOR EACH ROW
EXECUTE FUNCTION csng.normalize_container_ip();

CREATE OR REPLACE VIEW api.ct_appdata_mounts AS
SELECT
    c.hostname,
    am.dataset,
    am.username,
    am.purpose,
    am.destination
FROM csng.containers c
JOIN csng.container_components cc
    ON cc.hostname = c.hostname
JOIN csng.component_users cu
    ON cu.component = cc.component
JOIN csng.appdata_mounts am
    ON am.username = cu.username
WHERE cc.component IN (
    SELECT component FROM csng.components WHERE enabled
)
AND am.enabled;

GRANT SELECT ON api.ct_appdata_mounts TO web_anon;
NOTIFY pgrst, 'reload schema';

CREATE OR REPLACE VIEW api.ct_directories AS
SELECT
    source,
    destination,
    read_only
FROM csng.directories
WHERE enabled;

GRANT SELECT ON api.ct_directories TO web_anon;
NOTIFY pgrst, 'reload schema';


CREATE OR REPLACE VIEW api.ct_groups AS
SELECT DISTINCT
    cc.hostname,
    g.groupname,
    g.gid,
    g.description
FROM csng.container_components cc
JOIN csng.components c
    ON c.component = cc.component
JOIN csng.component_users cu
    ON cu.component = cc.component
JOIN csng.users u
    ON u.username = cu.username
JOIN csng.user_groups ug
    ON ug.username = u.username
JOIN csng.groups g
    ON g.groupname = ug.groupname
WHERE c.enabled
  AND u.enabled
  AND g.enabled;

GRANT SELECT ON api.ct_groups TO web_anon;
NOTIFY pgrst, 'reload schema';


ALTER TABLE csng.users
ADD COLUMN admin boolean NOT NULL DEFAULT false;
ALTER TABLE csng.users
ADD COLUMN email text;


-- GET /ct_accounts?hostname=eq.<hostname>
CREATE OR REPLACE VIEW api.ct_accounts AS
SELECT DISTINCT
    cc.hostname,
    u.username,
    u.uid,
    u.description,
    u.email,
    u.home,
    u.login,
    u.admin
FROM csng.container_components cc
JOIN csng.components c
    ON c.component = cc.component
JOIN csng.component_users cu
    ON cu.component = cc.component
JOIN csng.users u
    ON u.username = cu.username
WHERE c.enabled
  AND u.enabled;

GRANT SELECT ON api.ct_accounts TO web_anon;
NOTIFY pgrst, 'reload schema';


-- GET /ct_admins
CREATE OR REPLACE VIEW api.ct_admins AS
SELECT
    username,
    uid,
    description
FROM csng.users
WHERE admin = true
  AND enabled = true;

GRANT SELECT ON api.ct_admins TO web_anon;

NOTIFY pgrst, 'reload schema';CREATE OR REPLACE VIEW api.ct_user_groups AS
SELECT DISTINCT
    cc.hostname,
    ug.username,
    ug.groupname
FROM csng.container_components cc
JOIN csng.components c
    ON c.component = cc.component
JOIN csng.component_users cu
    ON cu.component = cc.component
JOIN csng.users u
    ON u.username = cu.username
JOIN csng.user_groups ug
    ON ug.username = u.username
JOIN csng.groups g
    ON g.groupname = ug.groupname
WHERE c.enabled
  AND u.enabled
  AND g.enabled;

GRANT SELECT ON api.ct_user_groups TO web_anon;
NOTIFY pgrst, 'reload schema';


CREATE OR REPLACE VIEW api.ct_apps AS
SELECT
    cc.hostname,
    cc.component
FROM csng.container_components cc
JOIN csng.components c
    ON c.component = cc.component
WHERE c.enabled;

GRANT SELECT ON api.ct_apps TO web_anon;
NOTIFY pgrst, 'reload schema';
