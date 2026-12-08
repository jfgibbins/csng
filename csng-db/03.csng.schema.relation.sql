-- Container relationships

CREATE TABLE IF NOT EXISTS csng.container_components (
    hostname    text NOT NULL REFERENCES csng.containers(hostname) ON DELETE CASCADE,
    component   text NOT NULL REFERENCES csng.components(component) ON DELETE RESTRICT,
    PRIMARY KEY (hostname, component)
);

CREATE TABLE IF NOT EXISTS csng.container_tags (
    hostname    text NOT NULL REFERENCES csng.containers(hostname) ON DELETE CASCADE,
    tag         text NOT NULL REFERENCES csng.tags(tag) ON DELETE RESTRICT,
    PRIMARY KEY (hostname, tag)
);

-- Package/component relationships

CREATE TABLE IF NOT EXISTS csng.package_components (
    package     text NOT NULL REFERENCES csng.packages(package) ON DELETE CASCADE,
    component   text NOT NULL REFERENCES csng.components(component) ON DELETE RESTRICT,
    PRIMARY KEY (package, component)
);

-- Component relationships

CREATE TABLE IF NOT EXISTS csng.component_dependencies (
    component             text NOT NULL REFERENCES csng.components(component) ON DELETE CASCADE,
    dependency            text NOT NULL REFERENCES csng.components(component) ON DELETE RESTRICT,
    PRIMARY KEY (component, dependency),
    CHECK (component <> dependency)
);

CREATE TABLE IF NOT EXISTS csng.component_users (
    component   text NOT NULL REFERENCES csng.components(component) ON DELETE CASCADE,
    username    text NOT NULL REFERENCES csng.users(username) ON DELETE RESTRICT,
    PRIMARY KEY (component, username)
);

-- User/group relationships

CREATE TABLE IF NOT EXISTS csng.user_groups (
    username    text NOT NULL REFERENCES csng.users(username) ON DELETE CASCADE,
    groupname   text NOT NULL REFERENCES csng.groups(groupname) ON DELETE RESTRICT,
    PRIMARY KEY (username, groupname)
);
