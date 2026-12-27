Functions Organized by Category / Purpose
The functions are grouped by their primary responsibility. Functions that support a larger workflow are placed with the category they primarily serve.
1. Operating System and Environment Detection
- get_os_info
- get_os_version_major
- get_system_arch
- get_fallback_suite
- get_parallel_jobs
- is_debian
- is_ubuntu
- is_lts_version
2. Package Management
- ensure_apt_working
- wait_for_apt
- is_apt_locked
- is_package_installed
- install_packages_with_retry
- upgrade_package
- upgrade_packages_with_retry
- hold_package_version
- unhold_package_version
- should_upgrade
- verify_package_source
3. Repository and GPG Management
- prepare_repository_setup
- manage_tool_repository
- setup_deb822_repo
- verify_repo_available
- download_gpg_key
- verify_gpg_fingerprint
- cleanup_old_repo_files
- cleanup_orphaned_sources
- cleanup_tool_keyrings
4. Dependency and System Prerequisites
- ensure_dependencies
- ensure_docker
- setup_docker
- ensure_usr_local_bin_persist
- setup_nonfree
5. HTTP, API, and Network Requests
- curl_api_with_retry
- curl_with_retry
- codeberg_api_call
- github_api_call
- prompt_for_github_token
- validate_github_token
6. Release and Version Discovery
- check_for_release
- check_for_codeberg_release
- check_for_gh_release
- check_for_gh_branch
- check_for_gh_tag
- check_for_gl_release
- get_latest_codeberg_release
- get_latest_github_release
- get_latest_gh_tag
- get_latest_gitlab_release
- get_latest_gl_tag
- extract_version_from_json
- get_cached_version
- cache_installed_version
- should_update_tool
- version_gt
- version_matches_spec
7. File Download and Extraction
- curl_download
- download_file
- download_with_progress
- create_temp_dir
8. Release Deployment and Installation
- fetch_and_deploy_release
- fetch_and_deploy_codeberg_release
- fetch_and_deploy_gh_release
- fetch_and_deploy_gh_branch
- fetch_and_deploy_gh_tag
- fetch_and_deploy_gl_release
- fetch_and_deploy_gl_tag
- fetch_and_deploy_from_url
9. Backup, Restore, and Cleanup
- create_backup
- restore_backup
- cleanup_legacy_install
- remove_old_tool_version
10. Service and Process Management
- enable_and_start_service
- is_service_enabled
- is_service_running
- safe_service_restart
- stop_all_services
11. Configuration and Certificate Management
- edit_yaml_config
- create_self_signed_cert
- nginx_enable_site
- get_php_fpm_socket
12. Installation Diagnostics and Timing
- debug_log
- start_timer
- end_timer
13. Language Runtime and Development Tool Installation
- get_default_nodejs_version
- get_default_php_version
- get_default_python_version
- setup_composer
- setup_dotnet
- setup_go
- setup_java
- setup_java_memory
- setup_nodejs
- setup_php
- setup_ruby
- setup_rust
- rust_prune_toolchains
- setup_uv
14. Application and Database Installation
- setup_adminer
- setup_clickhouse
- setup_mariadb
- setup_mariadb_db
- setup_meilisearch
- setup_mongodb
- setup_mysql
- setup_mysql_db
- setup_postgresql
- setup_postgresql_db
- mongodb_get_fcv
- mongodb_set_fcv
15. Utility and Media Tool Installation
- setup_ffmpeg
- setup_gs
- setup_hwaccel
- setup_imagemagick
- setup_local_ip_helper
- setup_nltk
- setup_yq
- verify_tool_version