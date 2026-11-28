#!/usr/bin/env bash
is_installed() { command -v ncdu >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://dev.yorhel.nl/download/ncdu-2.1.1-linux-x86_64.tar.gz'; hash=4a8fdfe634b63b86934bee4e5e6956c9309aab4ef86de08d5fa93be1344c765c; member='ncdu' ;;
        aarch64) url='https://dev.yorhel.nl/download/ncdu-2.1.1-linux-aarch64.tar.gz'; hash=a6b53b9741362567b8cee7fd6a95b76717100d31e6c070d48d7342572796421c; member='ncdu' ;;
    esac
    install_verified_release "$url" "$hash" "$member" ncdu
}
