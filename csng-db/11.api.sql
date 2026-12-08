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
