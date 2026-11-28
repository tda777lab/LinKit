#!/usr/bin/env bash
is_installed() { command -v tmux >/dev/null 2>&1; }
install_package() { install_system_package tmux; }
