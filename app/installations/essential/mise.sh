install() {
    install_package "mise" aur
    activate_zsh_plugin "mise"

    # pipx runs on the system's Python, so it stays when mise installs a newer Python.
    install_package "python-pipx"

    install_mise_defaults
    status "Installing Node.js, Python and Yarn with mise..."
    local tools
    readarray -t tools < <(mise_default_tools)
    if ! managed_mise install "${tools[@]}"; then
        status "Failed to install Node.js, Python and Yarn with mise."
        return 1
    fi
}

uninstall() {
    rm -f "$MISE_DEFAULTS_FILE"
    uninstall_package "mise" aur
}
