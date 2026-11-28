#!/usr/bin/env bash
is_installed() { command -v posting >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/darrenburns/posting/releases/download/v3.0.0-beta.1/posting_3.0.0-beta.1_linux_amd64.tar.gz'; hash=cbbd885e9025877187e8e9cea1470de59a15fecbd41373b545e102dc428dd6fa; member='posting' ;;
        aarch64) url='https://github.com/darrenburns/posting/releases/download/v3.0.0-beta.1/posting_3.0.0-beta.1_linux_arm64.tar.gz'; hash=601de7f19bdecbaf28d94d4b35c044821b63a1c3433ad1306c8a5834abdbdc84; member='posting' ;;
    esac
    install_verified_release "$url" "$hash" "$member" posting
}
