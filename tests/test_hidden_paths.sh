#!/usr/bin/env bash
# Exercise the real selection path with a fake MPD client; no playback changes.
set -euo pipefail
repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
cat > "$test_dir/mpc" <<'MOCK'
#!/usr/bin/env bash
while (( $# )); do
    case "$1" in
        find)
            printf '%s\n' \
                'Artist/.stversions/old.mp3' \
                '.hidden/track.mp3' \
                'Artist/Album/.hidden.mp3' \
                'Artist/Album/track.v2.mp3' \
                'Artist/Album/next song.mp3'
            exit 0 ;;
        add)
            printf '%s\n' "$2" >> "$MPDC_TEST_LOG"
            exit 0 ;;
        play) exit 0 ;;
    esac
    shift
done
MOCK
chmod +x "$test_dir/mpc"
export MPDC_TEST_LOG="$test_dir/added"
PATH="$test_dir:$PATH" MPD_HOST=localhost MPD_PASS=test MPD_PORT=6600 \
    "$repo_dir/mpdcontrol.sh" --input source:genre payload:test --append --limit 2
printf '%s\n' 'Artist/Album/track.v2.mp3' 'Artist/Album/next song.mp3' > "$test_dir/expected"
diff -u "$test_dir/expected" "$MPDC_TEST_LOG"

# The unrestricted path must use the same filter; findadd would bypass it.
: > "$MPDC_TEST_LOG"
PATH="$test_dir:$PATH" MPD_HOST=localhost MPD_PASS=test MPD_PORT=6600 \
    "$repo_dir/mpdcontrol.sh" --input source:album payload:test --append
diff -u "$test_dir/expected" "$MPDC_TEST_LOG"
