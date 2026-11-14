# from https://github.com/luanti-org/minetest_game/blob/master/utils/optimize_textures.sh
# added multicore support
# made stdout a bit nicer to read :)
# changed to run in . so run this at repo root using ./util/scripts/optimize_pngs.sh
find . -name '*.png' -print0 | xargs -0 -n 1 -P $(nproc) bash -c 'for img; do optipng -q -o7 -zm1-9 -nc -strip all -clobber "$img" && echo "Optimized: $img"; done' _