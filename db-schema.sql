--
-- PostgreSQL database dump
--

\restrict GCI2KHzkFEfrlPDa7xwwX6NCRTjomNtA4m2HB05ny5jIPy3rGT9UwuXgdsfkwvv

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


SET default_tablespace = '';

SET default_table_access_method = heap;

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
-- Name: container_tags; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.container_tags (
    hostname text NOT NULL,
    tag text NOT NULL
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
    unprivileged boolean DEFAULT true NOT NULL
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
-- Name: groups; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.groups (
    groupname text NOT NULL,
    gid integer NOT NULL,
    description text,
    enabled boolean DEFAULT true NOT NULL
);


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
-- Name: storage; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.storage (
    storage_id text NOT NULL,
    description text,
    content text[] NOT NULL,
    enabled boolean DEFAULT true NOT NULL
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
-- Name: user_groups; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.user_groups (
    username text NOT NULL,
    groupname text NOT NULL
);


--
-- Name: users; Type: TABLE; Schema: csng; Owner: -
--

CREATE TABLE csng.users (
    username text NOT NULL,
    uid integer NOT NULL,
    description text,
    home text,
    shell text DEFAULT '/usr/sbin/nologin'::text NOT NULL,
    login boolean DEFAULT false NOT NULL,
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

\unrestrict GCI2KHzkFEfrlPDa7xwwX6NCRTjomNtA4m2HB05ny5jIPy3rGT9UwuXgdsfkwvv

