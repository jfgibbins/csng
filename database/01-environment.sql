BEGIN;

CREATE SCHEMA IF NOT EXISTS csng;

-- Operating systems and image builds
CREATE TABLE IF NOT EXISTS csng.operating_systems (
    id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    os              text NOT NULL,
    build           text NOT NULL DEFAULT '',
    version         text NOT NULL DEFAULT 'latest',
    description     text,
    enabled         boolean NOT NULL DEFAULT true,
    UNIQUE (os, version, build)
);

-- Proxmox storage definitions
CREATE TABLE IF NOT EXISTS csng.storage (
    storage_id      text PRIMARY KEY,
    description     text,
    content         text[] NOT NULL,
    enabled         boolean NOT NULL DEFAULT true
);

-- ZFS datasets available to CSNG
CREATE TABLE IF NOT EXISTS csng.zfs_datasets (
    dataset         text PRIMARY KEY,
    description     text,
    mountpoint      text NOT NULL UNIQUE,
    storage_class   text NOT NULL,
    purpose         text,
    enabled         boolean NOT NULL DEFAULT true
);

-- Container resource profiles
CREATE TABLE IF NOT EXISTS csng.resource_profiles (
    profile_id      text PRIMARY KEY,
    name            text NOT NULL UNIQUE,
    description     text,
    cores           integer NOT NULL CHECK (cores > 0),
    memory          integer NOT NULL CHECK (memory > 0),
    disk            integer NOT NULL CHECK (disk > 0),
    enabled         boolean NOT NULL DEFAULT true
);

-- Networks
CREATE TABLE IF NOT EXISTS csng.networks (
    network_id      text PRIMARY KEY,
    description     text,
    bridge          text NOT NULL,
    subnet          cidr NOT NULL,
    gateway         inet,
    vlan            integer,
    dns             inet[] NOT NULL DEFAULT '{}',
    enabled         boolean NOT NULL DEFAULT true
);

-- Environment-wide tags
CREATE TABLE IF NOT EXISTS csng.tags (
    tag             text PRIMARY KEY,
    description     text,
    enabled         boolean NOT NULL DEFAULT true
);

COMMIT;
