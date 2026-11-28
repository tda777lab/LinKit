#!/usr/bin/env bash
is_installed() { command -v jq >/dev/null 2>&1; }
install_package() { install_system_package jq; }
