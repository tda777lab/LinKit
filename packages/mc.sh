#!/usr/bin/env bash
is_installed() { command -v mc >/dev/null 2>&1; }
install_package() { install_system_package mc; }
