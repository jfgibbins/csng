CREATE SCHEMA IF NOT EXISTS csng;

-- =========================================================
-- CONTAINERS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.containers (
    hostname                text PRIMARY KEY,
    container_id            integer NOT NULL UNIQUE,
    description             text,
    notes                   text,

    operating_system_id     bigint REFERENCES csng.operating_systems(id) ON DELETE RESTRICT,
    profile_id              text REFERENCES csng.resource_profiles(profile_id) ON DELETE RESTRICT,
    network_id              text REFERENCES csng.networks(network_id) ON DELETE RESTRICT,
    storage_id              text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT,
    template_id             text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT,

    ip                      inet,
    interface               text NOT NULL DEFAULT 'eth0',
    unprivileged            boolean NOT NULL DEFAULT true
);


-- =========================================================
-- PACKAGES
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.packages (
    package         text PRIMARY KEY,
    description     text,
    version         text,
    enabled         boolean NOT NULL DEFAULT true
);


-- =========================================================
-- COMPONENTS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.components (
    component       text PRIMARY KEY,
    description     text,
    cores           integer NOT NULL DEFAULT 0 CHECK (cores >= 0),
    memory          integer NOT NULL DEFAULT 0 CHECK (memory >= 0),
    disk            integer NOT NULL DEFAULT 0 CHECK (disk >= 0),
    enabled         boolean NOT NULL DEFAULT true
);


-- =========================================================
-- USERS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.users (
    username        text PRIMARY KEY,
    uid             integer NOT NULL UNIQUE,
    description     text,
    email           text,
    home            boolean NOT NULL DEFAULT false,
    shell           text NOT NULL DEFAULT '/usr/sbin/nologin',
    login           boolean NOT NULL DEFAULT false,
    admin           boolean NOT NULL DEFAULT false,
    enabled         boolean NOT NULL DEFAULT true
);


-- =========================================================
-- GROUPS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.groups (
    groupname       text PRIMARY KEY,
    gid             integer NOT NULL UNIQUE,
    description     text,
    enabled         boolean NOT NULL DEFAULT true
);


-- =========================================================
-- APPDATA MOUNTS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.appdata_mounts (
    id                  bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset             text NOT NULL REFERENCES csng.zfs_datasets(dataset) ON DELETE RESTRICT,
    username            text NOT NULL REFERENCES csng.users(username) ON DELETE RESTRICT,
    purpose             text NOT NULL,
    destination         text NOT NULL,
    description         text,
    enabled             boolean NOT NULL DEFAULT true,

    UNIQUE (destination)
);


-- =========================================================
-- DIRECTORIES
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.directories (
    id                  bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source              text NOT NULL,
    destination         text NOT NULL,
    username            text REFERENCES csng.users(username) ON DELETE RESTRICT,
    groupname           text REFERENCES csng.groups(groupname) ON DELETE RESTRICT,
    mode                text,
    read_only           boolean NOT NULL DEFAULT false,
    backup              boolean NOT NULL DEFAULT false,
    description         text,
    enabled             boolean NOT NULL DEFAULT true,

    UNIQUE (source, destination)
);


-- =========================================================
-- DEPLOYMENT DEFAULTS
-- =========================================================

CREATE TABLE IF NOT EXISTS csng.deployment_defaults (
    id                      boolean PRIMARY KEY DEFAULT true CHECK (id),

    operating_system_id     bigint REFERENCES csng.operating_systems(id) ON DELETE RESTRICT,
    profile_id              text REFERENCES csng.resource_profiles(profile_id) ON DELETE RESTRICT,
    network_id              text REFERENCES csng.networks(network_id) ON DELETE RESTRICT,

    interface               text NOT NULL DEFAULT 'eth0',
    unprivileged            boolean NOT NULL DEFAULT true,

    lxc_storage_id          text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT,
    vm_storage_id           text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT,
    template_storage_id     text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT,
    iso_storage_id          text REFERENCES csng.storage(storage_id) ON DELETE RESTRICT
);
