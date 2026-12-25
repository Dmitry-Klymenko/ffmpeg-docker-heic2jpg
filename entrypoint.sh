#!/bin/sh
set -o pipefail

path=${INPUT_PATH:-}
mask=${INPUT_REGEX:-\.(heic|heif)$}
ext=${OUTPUT_EXT:-jpg}
priority=${PROCESS_NICE:-10}

case "/$path/" in
    */../*) echo "INPUT_PATH must stay within /input" >&2; exit 1 ;;
esac
case "$ext" in
    *[!a-zA-Z0-9]*) echo "OUTPUT_EXT must be an extension without a dot" >&2; exit 1 ;;
esac
if printf '\n' | grep -Ei -- "$mask" >/dev/null; then
    :
elif [ "$?" -ne 1 ]; then
    exit 1
fi

cd /input || exit 1
inputs=$(mktemp) || exit 1
staging=
trap 'rm -f -- "$inputs"; if [ -n "$staging" ]; then rm -rf -- "$staging"; fi' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

find "./$path" -type f -print0 | sort -z > "$inputs" || exit 1

processed=0
skipped=0
failed=0
while IFS= read -r -d '' input; do
    # grep -z applies the regex to the complete path, including embedded newlines.
    if ! printf '%s\0' "${input#./}" | grep -Eiz -- "$mask" >/dev/null; then
        continue
    fi

    relative=${input#./}
    output="/output/${relative%.*}.$ext"
    if [ -f "$output" ]; then
        echo "File already exists, skipping: $output"
        skipped=$((skipped + 1))
        continue
    fi

    directory=$(dirname -- "$output")
    if ! mkdir -p -- "$directory" ||
        ! staging=$(mktemp -d "$directory/.heic2jpg.XXXXXX"); then
        echo "Cannot stage output: $output" >&2
        failed=$((failed + 1))
        continue
    fi
    staged="$staging/image.$ext"

    if nice -n "$priority" ffmpeg -nostdin -n -hide_banner -loglevel error -xerror \
        -i "$input" -frames:v 1 "$@" "$staged" </dev/null && [ -s "$staged" ]; then
        if ! nice -n "$priority" exiftool -overwrite_original -TagsFromFile "$input" \
            '-all:all>all:all' "$staged" </dev/null; then
            echo "Warning: Could not copy metadata from $input" >&2
        fi

        if touch -r "$input" -- "$staged" && mv --update=none -T -- "$staged" "$output"; then
            if [ -e "$staged" ]; then
                echo "File already exists, skipping: $output"
                skipped=$((skipped + 1))
            else
                processed=$((processed + 1))
            fi
        else
            echo "Cannot publish output: $output" >&2
            failed=$((failed + 1))
        fi
    else
        echo "Conversion failed: $input" >&2
        failed=$((failed + 1))
    fi

    rm -rf -- "$staging" || exit 1
    staging=
done < "$inputs"

echo "Finished. Total images: $((processed + skipped + failed)). Processed: $processed. Skipped files: $skipped. Failed: $failed"
[ "$failed" -eq 0 ]
