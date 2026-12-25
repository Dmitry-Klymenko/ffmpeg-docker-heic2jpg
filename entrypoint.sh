#!/bin/sh
set -o pipefail

path=${INPUT_PATH:-}
mask=${INPUT_REGEX:-\.(heic|heif)$}
ext=${OUTPUT_EXT:-jpg}
priority=${PROCESS_NICE:-10}
quality=${JPEG_QUALITY:-2}
case "$quality" in
    [1-9]|[12][0-9]|3[01]) ;;
    *) echo "JPEG_QUALITY must be 1-31" >&2; exit 1 ;;
esac

case "/$path/" in
    */../*) echo "INPUT_PATH must stay within /input" >&2; exit 1 ;;
esac
case "$ext" in
    *[!a-zA-Z0-9]*) echo "OUTPUT_EXT must be an extension without a dot" >&2; exit 1 ;;
esac
if printf '\0' | grep -Eiz -- "$mask" >/dev/null; then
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

metadata_warnings=0
processed=0
skipped=0
failed=0
while IFS= read -r -d '' input; do
    # grep -z applies the regex to the complete path, including embedded newlines.
    if printf '%s\0' "${input#./}" | grep -Eiz -- "$mask" >/dev/null; then
        :
    else
        rc=$?
        if [ "$rc" -eq 1 ]; then
            continue
        fi
        echo "Filename filter failed: $input" >&2
        exit "$rc"
    fi

    relative=${input#./}
    output="/output/${relative%.*}.$ext"
    if [ -f "$output" ]; then
        echo "File already exists, skipping: $output"
        skipped=$((skipped + 1))
        continue
    fi

    directory=${output%/*}
    if ! mkdir -p -- "$directory" ||
        ! staging=$(mktemp -d "$directory/.heic2jpg.XXXXXX"); then
        echo "Cannot stage output: $output" >&2
        failed=$((failed + 1))
        continue
    fi
    staged="$staging/image.$ext"

    if nice -n "$priority" ffmpeg -nostdin -n -hide_banner -loglevel error -xerror \
        -i "$input" -frames:v 1 -q:v "$quality" "$@" "$staged" </dev/null && [ -s "$staged" ]; then
        if ! nice -n "$priority" exiftool -overwrite_original -TagsFromFile "$input" \
            '-EXIF:DateTimeOriginal' '-EXIF:CreateDate' '-EXIF:ModifyDate' '-EXIF:OffsetTime*' '-EXIF:SubSecTime*' '-GPS:all' '-EXIF:Make' '-EXIF:Model' '-EXIF:LensModel' '-EXIF:ExposureTime' '-EXIF:FNumber' '-EXIF:ISO' '-EXIF:FocalLength' '-XMP:Title' '-XMP:Description' '-XMP:Subject' '-Orientation#=1' "$staged" </dev/null; then
            metadata_warnings=$((metadata_warnings + 1))
            echo "Warning: Could not copy metadata from $input" >&2
        fi

        if ! ffmpeg -nostdin -hide_banner -loglevel error -xerror -i "$staged" -f null - </dev/null; then
            echo "Output validation failed: $output" >&2
            failed=$((failed + 1))
        elif touch -r "$input" -- "$staged" && mv --update=none -T -- "$staged" "$output"; then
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

echo "Finished. Total images: $((processed + skipped + failed)). Processed: $processed. Skipped files: $skipped. Failed: $failed. Metadata warnings: $metadata_warnings"
[ "$failed" -eq 0 ]
