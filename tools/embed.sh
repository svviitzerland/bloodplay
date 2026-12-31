#!/bin/sh
# Puts the files of app/template into app/template_data.blood, because Blood programs carry no files.
cd "$(dirname "$0")/.." || exit 1
out=app/template_data.blood
{
    echo '/// Made by tools/embed.sh from app/template. Do not edit.'
    echo 'namespace bloodplay'
    echo
    printf 'pub const EDITOR: str = r###"'; cat app/template/editor.lua; echo '"###'
    echo
    echo '/// The files of a new game: path and text.'
    echo 'pub const TEMPLATE: [(str, str); 6] = ['
    for f in scenes/main.json scripts/hero.lua scripts/drop.lua scripts/camera.lua AGENTS.md .gitignore; do
        printf '    ("%s", r###"' "$f"; cat "app/template/$f"; echo '"###),'
    done
    echo ']'
} > "$out"
