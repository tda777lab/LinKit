#!/usr/bin/env bash
is_installed() { command -v termide >/dev/null 2>&1; }
install_package() {
    local url hash member
    case $ARCH in
        x86_64) url='https://github.com/termide/termide/releases/download/0.50.0/termide-0.50.0-x86_64-unknown-linux-musl.tar.gz'; hash=f1d622633c5a7dc8c54590d95a13452ce1624152fb89f95131971e0755028ea6; member='termide' ;;
        aarch64) url='https://github.com/termide/termide/releases/download/0.50.0/termide-0.50.0-aarch64-unknown-linux-musl.tar.gz'; hash=53e9cc6a502a49bc2a523c5c20cebb156f321bde1a5e209aadc3dff0aaa0ec88; member='termide' ;;
    esac
    install_verified_release "$url" "$hash" "$member" termide
}
