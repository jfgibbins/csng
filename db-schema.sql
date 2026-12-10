--
-- PostgreSQL database dump
--

\restrict trlBTNaa2TtLskJMCHPzAnZDs3IlgtehpzJ7dwdjTbDjcYpqK7Tal1IlKcYvAFC

-- Dumped from database version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)
-- Dumped by pg_dump version 18.7 (Ubuntu 18.7-0ubuntu0.26.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: api; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA api;


--
-- Name: csng; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA csng;


--
-- Name: normalize_container_ip(); Type: FUNCTION; Schema: csng; Owner: -
--

CREATE FUNCTION csng.normalize_container_ip() RETURNS trigger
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


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: component_users; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.component_users (
    component text NOT NULL,
    username text NOT NULL
);


--
-- Name: components; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.components (
    component text NOT NULL,
    description text,
    cores integer DEFAULT 0 NOT NULL,
    memory integer DEFAULT 0 NOT NULL,
    disk integer DEFAULT 0 NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    CONSTRAINT components_cores_check CHECK ((cores >= 0)),
    CONSTRAINT components_disk_check CHECK ((disk >= 0)),
    CONSTRAINT components_memory_check CHECK ((memory >= 0))
);


--
-- Name: container_components; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.container_components (
    hostname text NOT NULL,
    component text NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.users (
    username text CONSTRAINT users_new_username_not_null NOT NULL,
    uid integer CONSTRAINT users_new_uid_not_null NOT NULL,
    description text,
    email text,
    home boolean DEFAULT false CONSTRAINT users_new_home_not_null NOT NULL,
    login boolean DEFAULT false CONSTRAINT users_new_login_not_null NOT NULL,
    admin boolean DEFAULT false CONSTRAINT users_new_admin_not_null NOT NULL,
    enabled boolean DEFAULT true CONSTRAINT users_new_enabled_not_null NOT NULL
);


--
-- Name: ct_accounts; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_accounts AS
 SELECT DISTINCT cc.hostname,
    u.username,
    u.uid,
    u.description,
    u.email,
    u.home,
    u.login,
    u.admin
   FROM (((csng.container_components cc
     JOIN csng.components c ON ((c.component = cc.component)))
     JOIN csng.component_users cu ON ((cu.component = cc.component)))
     JOIN csng.users u ON ((u.username = cu.username)))
  WHERE (c.enabled AND u.enabled);


--
-- Name: ct_admins; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_admins AS
 SELECT username,
    uid,
    description
   FROM csng.users
  WHERE ((admin = true) AND (enabled = true));


--
-- Name: appdata_mounts; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.appdata_mounts (
    id bigint NOT NULL,
    dataset text NOT NULL,
    username text NOT NULL,
    purpose text NOT NULL,
    destination text NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: containers; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.containers (
    hostname text NOT NULL,
    container_id integer NOT NULL,
    description text,
    notes text,
    operating_system_id bigint,
    profile_id text,
    network_id text,
    storage_id text,
    ip inet,
    interface text DEFAULT 'eth0'::text NOT NULL,
    unprivileged boolean DEFAULT true NOT NULL,
    template_id text
);


--
-- Name: ct_appdata_mounts; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_appdata_mounts AS
 SELECT c.hostname,
    am.dataset,
    am.username,
    am.purpose,
    am.destination
   FROM (((csng.containers c
     JOIN csng.container_components cc ON ((cc.hostname = c.hostname)))
     JOIN csng.component_users cu ON ((cu.component = cc.component)))
     JOIN csng.appdata_mounts am ON ((am.username = cu.username)))
  WHERE ((cc.component IN ( SELECT components.component
           FROM csng.components
          WHERE components.enabled)) AND am.enabled);


--
-- Name: ct_apps; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_apps AS
 SELECT cc.hostname,
    cc.component
   FROM (csng.container_components cc
     JOIN csng.components c ON ((c.component = cc.component)))
  WHERE c.enabled;


--
-- Name: directories; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.directories (
    id bigint NOT NULL,
    source text NOT NULL,
    destination text NOT NULL,
    username text,
    groupname text,
    mode text,
    read_only boolean DEFAULT false NOT NULL,
    backup boolean DEFAULT false NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: ct_directories; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_directories AS
 SELECT source,
    destination,
    read_only
   FROM csng.directories
  WHERE enabled;


--
-- Name: groups; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.groups (
    groupname text NOT NULL,
    gid integer NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: user_groups; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.user_groups (
    username text NOT NULL,
    groupname text NOT NULL
);


--
-- Name: ct_groups; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_groups AS
 SELECT DISTINCT cc.hostname,
    g.groupname,
    g.gid,
    g.description
   FROM (((((csng.container_components cc
     JOIN csng.components c ON ((c.component = cc.component)))
     JOIN csng.component_users cu ON ((cu.component = cc.component)))
     JOIN csng.users u ON ((u.username = cu.username)))
     JOIN csng.user_groups ug ON ((ug.username = u.username)))
     JOIN csng.groups g ON ((g.groupname = ug.groupname)))
  WHERE (c.enabled AND u.enabled AND g.enabled);


--
-- Name: ct_id; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_id AS
 SELECT hostname,
    container_id
   FROM csng.containers;


--
-- Name: networks; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.networks (
    network_id text NOT NULL,
    description text,
    bridge text NOT NULL,
    subnet cidr NOT NULL,
    gateway inet,
    vlan integer,
    dns inet[] DEFAULT '{}'::inet[] NOT NULL,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: ct_network; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_network AS
 SELECT n.bridge,
    c.ip AS address,
    n.gateway,
    n.vlan,
    c.interface,
    c.hostname
   FROM (csng.containers c
     JOIN csng.networks n ON ((n.network_id = c.network_id)))
  WHERE (c.network_id IS NOT NULL);


--
-- Name: operating_systems; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.operating_systems (
    id bigint NOT NULL,
    os text NOT NULL,
    build text DEFAULT ''::text NOT NULL,
    version text DEFAULT 'latest'::text NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: ct_os; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_os AS
 SELECT os.os,
    os.version,
    os.build,
    c.hostname
   FROM (csng.containers c
     JOIN csng.operating_systems os ON ((os.id = c.operating_system_id)));


--
-- Name: resource_profiles; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.resource_profiles (
    profile_id text NOT NULL,
    name text NOT NULL,
    description text,
    cores integer NOT NULL,
    memory integer NOT NULL,
    disk integer NOT NULL,
    enabled boolean DEFAULT true NOT NULL,
    CONSTRAINT resource_profiles_cores_check CHECK ((cores > 0)),
    CONSTRAINT resource_profiles_disk_check CHECK ((disk > 0)),
    CONSTRAINT resource_profiles_memory_check CHECK ((memory > 0))
);


--
-- Name: ct_resources; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_resources AS
 SELECT rp.cores,
    rp.memory,
    rp.disk,
    c.hostname
   FROM (csng.containers c
     JOIN csng.resource_profiles rp ON ((rp.profile_id = c.profile_id)));


--
-- Name: ct_storage; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_storage AS
 SELECT hostname,
    jsonb_build_array(storage_id, template_id) AS storage_args
   FROM csng.containers c
  WHERE ((storage_id IS NOT NULL) AND (template_id IS NOT NULL));


--
-- Name: container_tags; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.container_tags (
    hostname text NOT NULL,
    tag text NOT NULL
);


--
-- Name: ct_tags; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_tags AS
 SELECT hostname,
    tag
   FROM csng.container_tags;


--
-- Name: ct_user_groups; Type: VIEW; Schema: api; Owner: -
--

CREATE VIEW api.ct_user_groups AS
 SELECT DISTINCT cc.hostname,
    ug.username,
    ug.groupname
   FROM (((((csng.container_components cc
     JOIN csng.components c ON ((c.component = cc.component)))
     JOIN csng.component_users cu ON ((cu.component = cc.component)))
     JOIN csng.users u ON ((u.username = cu.username)))
     JOIN csng.user_groups ug ON ((ug.username = u.username)))
     JOIN csng.groups g ON ((g.groupname = ug.groupname)))
  WHERE (c.enabled AND u.enabled AND g.enabled);


--
-- Name: appdata_mounts_id_seq; Type: SEQUENCE; Schema: csng; Owner: -
--

ALTER TABLE csng.appdata_mounts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME csng.appdata_mounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: component_dependencies; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.component_dependencies (
    component text NOT NULL,
    dependency text NOT NULL,
    CONSTRAINT component_dependencies_check CHECK ((component <> dependency))
);


--
-- Name: deployment_defaults; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.deployment_defaults (
    id boolean DEFAULT true NOT NULL,
    operating_system_id bigint,
    profile_id text,
    network_id text,
    interface text DEFAULT 'eth0'::text NOT NULL,
    unprivileged boolean DEFAULT true NOT NULL,
    lxc_storage_id text,
    vm_storage_id text,
    template_storage_id text,
    iso_storage_id text,
    CONSTRAINT deployment_defaults_id_check CHECK (id)
);


--
-- Name: directories_id_seq; Type: SEQUENCE; Schema: csng; Owner: -
--

ALTER TABLE csng.directories ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME csng.directories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: operating_systems_id_seq; Type: SEQUENCE; Schema: csng; Owner: -
--

ALTER TABLE csng.operating_systems ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME csng.operating_systems_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: package_components; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.package_components (
    package text NOT NULL,
    component text NOT NULL
);


--
-- Name: packages; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.packages (
    package text NOT NULL,
    description text,
    version text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: storage; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.storage (
    storage_id text NOT NULL,
    description text,
    content text[] NOT NULL,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: storage_template; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.storage_template (
    storage_id text NOT NULL,
    template_storage_id text NOT NULL
);


--
-- Name: tags; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.tags (
    tag text NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: zfs_datasets; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.zfs_datasets (
    dataset text NOT NULL,
    description text,
    mountpoint text NOT NULL,
    storage_class text NOT NULL,
    purpose text,
    enabled boolean DEFAULT true NOT NULL
);


--
-- Name: appdata_mounts appdata_mounts_destination_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.appdata_mounts
    ADD CONSTRAINT appdata_mounts_destination_key UNIQUE (destination);


--
-- Name: appdata_mounts appdata_mounts_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.appdata_mounts
    ADD CONSTRAINT appdata_mounts_pkey PRIMARY KEY (id);


--
-- Name: component_dependencies component_dependencies_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_dependencies
    ADD CONSTRAINT component_dependencies_pkey PRIMARY KEY (component, dependency);


--
-- Name: component_users component_users_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_users
    ADD CONSTRAINT component_users_pkey PRIMARY KEY (component, username);


--
-- Name: components components_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.components
    ADD CONSTRAINT components_pkey PRIMARY KEY (component);


--
-- Name: container_components container_components_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_components
    ADD CONSTRAINT container_components_pkey PRIMARY KEY (hostname, component);


--
-- Name: container_tags container_tags_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_tags
    ADD CONSTRAINT container_tags_pkey PRIMARY KEY (hostname, tag);


--
-- Name: containers containers_container_id_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_container_id_key UNIQUE (container_id);


--
-- Name: containers containers_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_pkey PRIMARY KEY (hostname);


--
-- Name: deployment_defaults deployment_defaults_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_pkey PRIMARY KEY (id);


--
-- Name: directories directories_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.directories
    ADD CONSTRAINT directories_pkey PRIMARY KEY (id);


--
-- Name: directories directories_source_destination_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.directories
    ADD CONSTRAINT directories_source_destination_key UNIQUE (source, destination);


--
-- Name: groups groups_gid_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.groups
    ADD CONSTRAINT groups_gid_key UNIQUE (gid);


--
-- Name: groups groups_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.groups
    ADD CONSTRAINT groups_pkey PRIMARY KEY (groupname);


--
-- Name: networks networks_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.networks
    ADD CONSTRAINT networks_pkey PRIMARY KEY (network_id);


--
-- Name: operating_systems operating_systems_os_version_build_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.operating_systems
    ADD CONSTRAINT operating_systems_os_version_build_key UNIQUE (os, version, build);


--
-- Name: operating_systems operating_systems_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.operating_systems
    ADD CONSTRAINT operating_systems_pkey PRIMARY KEY (id);


--
-- Name: package_components package_components_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.package_components
    ADD CONSTRAINT package_components_pkey PRIMARY KEY (package, component);


--
-- Name: packages packages_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.packages
    ADD CONSTRAINT packages_pkey PRIMARY KEY (package);


--
-- Name: resource_profiles resource_profiles_name_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.resource_profiles
    ADD CONSTRAINT resource_profiles_name_key UNIQUE (name);


--
-- Name: resource_profiles resource_profiles_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.resource_profiles
    ADD CONSTRAINT resource_profiles_pkey PRIMARY KEY (profile_id);


--
-- Name: storage storage_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.storage
    ADD CONSTRAINT storage_pkey PRIMARY KEY (storage_id);


--
-- Name: storage_template storage_template_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.storage_template
    ADD CONSTRAINT storage_template_pkey PRIMARY KEY (storage_id);


--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (tag);


--
-- Name: user_groups user_groups_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.user_groups
    ADD CONSTRAINT user_groups_pkey PRIMARY KEY (username, groupname);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (username);


--
-- Name: users users_uid_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.users
    ADD CONSTRAINT users_uid_key UNIQUE (uid);


--
-- Name: zfs_datasets zfs_datasets_mountpoint_key; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.zfs_datasets
    ADD CONSTRAINT zfs_datasets_mountpoint_key UNIQUE (mountpoint);


--
-- Name: zfs_datasets zfs_datasets_pkey; Type: CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.zfs_datasets
    ADD CONSTRAINT zfs_datasets_pkey PRIMARY KEY (dataset);


--
-- Name: containers normalize_container_ip; Type: TRIGGER; Schema: csng; Owner: -
--

CREATE TRIGGER normalize_container_ip BEFORE INSERT OR UPDATE OF ip, network_id ON csng.containers FOR EACH ROW EXECUTE FUNCTION csng.normalize_container_ip();


--
-- Name: appdata_mounts appdata_mounts_dataset_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.appdata_mounts
    ADD CONSTRAINT appdata_mounts_dataset_fkey FOREIGN KEY (dataset) REFERENCES csng.zfs_datasets(dataset) ON DELETE RESTRICT;


--
-- Name: appdata_mounts appdata_mounts_username_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.appdata_mounts
    ADD CONSTRAINT appdata_mounts_username_fkey FOREIGN KEY (username) REFERENCES csng.users(username) ON DELETE RESTRICT;


--
-- Name: component_dependencies component_dependencies_component_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_dependencies
    ADD CONSTRAINT component_dependencies_component_fkey FOREIGN KEY (component) REFERENCES csng.components(component) ON DELETE CASCADE;


--
-- Name: component_dependencies component_dependencies_dependency_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_dependencies
    ADD CONSTRAINT component_dependencies_dependency_fkey FOREIGN KEY (dependency) REFERENCES csng.components(component) ON DELETE RESTRICT;


--
-- Name: component_users component_users_component_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_users
    ADD CONSTRAINT component_users_component_fkey FOREIGN KEY (component) REFERENCES csng.components(component) ON DELETE CASCADE;


--
-- Name: component_users component_users_username_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.component_users
    ADD CONSTRAINT component_users_username_fkey FOREIGN KEY (username) REFERENCES csng.users(username) ON DELETE RESTRICT;


--
-- Name: container_components container_components_component_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_components
    ADD CONSTRAINT container_components_component_fkey FOREIGN KEY (component) REFERENCES csng.components(component) ON DELETE RESTRICT;


--
-- Name: container_components container_components_hostname_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_components
    ADD CONSTRAINT container_components_hostname_fkey FOREIGN KEY (hostname) REFERENCES csng.containers(hostname) ON DELETE CASCADE;


--
-- Name: container_tags container_tags_hostname_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_tags
    ADD CONSTRAINT container_tags_hostname_fkey FOREIGN KEY (hostname) REFERENCES csng.containers(hostname) ON DELETE CASCADE;


--
-- Name: container_tags container_tags_tag_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.container_tags
    ADD CONSTRAINT container_tags_tag_fkey FOREIGN KEY (tag) REFERENCES csng.tags(tag) ON DELETE RESTRICT;


--
-- Name: containers containers_network_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_network_id_fkey FOREIGN KEY (network_id) REFERENCES csng.networks(network_id) ON DELETE RESTRICT;


--
-- Name: containers containers_operating_system_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_operating_system_id_fkey FOREIGN KEY (operating_system_id) REFERENCES csng.operating_systems(id) ON DELETE RESTRICT;


--
-- Name: containers containers_profile_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES csng.resource_profiles(profile_id) ON DELETE RESTRICT;


--
-- Name: containers containers_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_storage_id_fkey FOREIGN KEY (storage_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: containers containers_template_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.containers
    ADD CONSTRAINT containers_template_id_fkey FOREIGN KEY (template_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_iso_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_iso_storage_id_fkey FOREIGN KEY (iso_storage_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_lxc_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_lxc_storage_id_fkey FOREIGN KEY (lxc_storage_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_network_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_network_id_fkey FOREIGN KEY (network_id) REFERENCES csng.networks(network_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_operating_system_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_operating_system_id_fkey FOREIGN KEY (operating_system_id) REFERENCES csng.operating_systems(id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_profile_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES csng.resource_profiles(profile_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_template_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_template_storage_id_fkey FOREIGN KEY (template_storage_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: deployment_defaults deployment_defaults_vm_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.deployment_defaults
    ADD CONSTRAINT deployment_defaults_vm_storage_id_fkey FOREIGN KEY (vm_storage_id) REFERENCES csng.storage(storage_id) ON DELETE RESTRICT;


--
-- Name: directories directories_groupname_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.directories
    ADD CONSTRAINT directories_groupname_fkey FOREIGN KEY (groupname) REFERENCES csng.groups(groupname) ON DELETE RESTRICT;


--
-- Name: directories directories_username_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.directories
    ADD CONSTRAINT directories_username_fkey FOREIGN KEY (username) REFERENCES csng.users(username) ON DELETE RESTRICT;


--
-- Name: package_components package_components_component_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.package_components
    ADD CONSTRAINT package_components_component_fkey FOREIGN KEY (component) REFERENCES csng.components(component) ON DELETE RESTRICT;


--
-- Name: package_components package_components_package_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.package_components
    ADD CONSTRAINT package_components_package_fkey FOREIGN KEY (package) REFERENCES csng.packages(package) ON DELETE CASCADE;


--
-- Name: storage_template storage_template_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.storage_template
    ADD CONSTRAINT storage_template_storage_id_fkey FOREIGN KEY (storage_id) REFERENCES csng.storage(storage_id);


--
-- Name: storage_template storage_template_template_storage_id_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.storage_template
    ADD CONSTRAINT storage_template_template_storage_id_fkey FOREIGN KEY (template_storage_id) REFERENCES csng.storage(storage_id);


--
-- Name: user_groups user_groups_groupname_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.user_groups
    ADD CONSTRAINT user_groups_groupname_fkey FOREIGN KEY (groupname) REFERENCES csng.groups(groupname) ON DELETE RESTRICT;


--
-- Name: user_groups user_groups_username_fkey; Type: FK CONSTRAINT; Schema: csng; Owner: -
--

ALTER TABLE ONLY csng.user_groups
    ADD CONSTRAINT user_groups_username_fkey FOREIGN KEY (username) REFERENCES csng.users(username) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict trlBTNaa2TtLskJMCHPzAnZDs3IlgtehpzJ7dwdjTbDjcYpqK7Tal1IlKcYvAFC

