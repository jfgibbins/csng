BEGIN;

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

COMMIT;
