#!/usr/bin/env bash
set -uo pipefail
ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if ! { exec 3<>/dev/tty; } 2>/dev/null; then
    echo 'Interactive help requires a controlling terminal (/dev/tty).' >&2
    exit 1
fi
screen() { printf '\033[2J\033[H' >&3; }
prompt() { printf '\n[1] Tools  [2] Port Forwarding  [3] Web Administration  [0] Exit\n> ' >&3; }
page=main
while :; do
    screen
    case $page in
        main) cat "$ROOT/help/main.txt" >&3 ;;
        tools)
            cat "$ROOT/help/tools.txt" >&3
            previous=''
            while IFS=$'\t' read -r name category description; do
                [[ $category == 'Web administration' ]] && continue
                if [[ $category != "$previous" ]]; then printf '\n%s\n' "$category" >&3; previous=$category; fi
                printf '  lk %-18s %s\n' "$name" "$description" >&3
            done < "$ROOT/catalog/terminal-tools.tsv" ;;
        ports) cat "$ROOT/help/ports.txt" >&3 ;;
        web)
            cat "$ROOT/help/web.txt" >&3
            while IFS=$'\t' read -r name category description; do
                [[ $category != 'Web administration' ]] || printf '  lk %-18s %s\n' "$name" "$description" >&3
            done < "$ROOT/catalog/terminal-tools.tsv" ;;
    esac
    prompt
    IFS= read -r choice <&3 || break
    case $choice in
        1) page=tools ;;
        2) page=ports ;;
        3) page=web ;;
        0|q|Q) break ;;
        '') page=main ;;
        *) printf 'Invalid choice. Press Enter.' >&3; IFS= read -r _ <&3 || break ;;
    esac
done
screen
