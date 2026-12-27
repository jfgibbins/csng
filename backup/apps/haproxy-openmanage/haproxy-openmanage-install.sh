#!/usr/bin/env bash

APP_DIR="/opt/haproxy-openmanage"

msg_info "Installing HAProxy OpenManager dependencies"
DEBIAN_FRONTEND=noninteractive $STD apt-get \
    -o Dpkg::Options::="--force-confold" \
    install -y \
    git \
    nginx \
    postgresql \
    redis-server \
    python3 \
    python3-dev \
    python3-venv \
    build-essential \
    libpq-dev || {
        msg_error "Failed to install system dependencies"
        exit 1
    }
msg_ok "Installed Nginx, PostgreSQL, Redis, and Python dependencies"

msg_info "Installing Node.js 22"
NODE_VERSION="22" NODE_MODULE="pnpm@^10" setup_nodejs || {
    msg_error "Failed to install Node.js"
    exit 1
}
msg_ok "Installed Node.js"

msg_info "Deploying HAProxy OpenManager source"
if [[ -d "${APP_DIR}/.git" ]]; then
    git -C "$APP_DIR" pull --ff-only || {
        msg_error "Failed to update HAProxy OpenManager source"
        exit 1
    }
else
    git clone --depth 1 \
        https://github.com/taylanbakircioglu/haproxy-openmanager.git \
        "$APP_DIR" || {
        msg_error "Failed to clone HAProxy OpenManager source"
        exit 1
    }
fi
msg_ok "Deployed HAProxy OpenManager source"

msg_info "Installing Python backend dependencies"

UV_PYTHON="3.14" setup_uv || {
    msg_error "Failed to install uv and Python"
    exit 1
}

uv venv \
    --python 3.14 \
    "${APP_DIR}/backend/.venv" || {
    msg_error "Failed to create Python virtual environment"
    exit 1
}

uv pip install \
    --python "${APP_DIR}/backend/.venv/bin/python" \
    -r "${APP_DIR}/backend/requirements.txt" || {
    msg_error "Failed to install Python backend dependencies"
    exit 1
}

msg_ok "Installed Python backend dependencies"

msg_info "Installing frontend dependencies"
cd "${APP_DIR}/frontend" || exit 1

export NODE_OPTIONS="--openssl-legacy-provider --max-old-space-size=2048"
export GENERATE_SOURCEMAP="false"
unset NODE_ENV

if [[ -f package-lock.json ]]; then
    $STD npm ci --include=dev --no-audit --no-fund || {
        msg_error "Failed to install frontend dependencies"
        exit 1
    }
else
    $STD npm install --include=dev --no-audit --no-fund || {
        msg_error "Failed to install frontend dependencies"
        exit 1
    }
fi

if [[ ! -x node_modules/.bin/react-scripts ]]; then
    msg_error "React Scripts was not installed"
    exit 1
fi

msg_ok "Installed frontend dependencies"

msg_info "Building frontend"
$STD npm run build || {
    msg_error "Frontend build failed"
    exit 1
}

if [[ ! -s "${APP_DIR}/frontend/build/index.html" ]]; then
    msg_error "Frontend build did not produce build/index.html"
    exit 1
fi

msg_ok "Built React frontend"
