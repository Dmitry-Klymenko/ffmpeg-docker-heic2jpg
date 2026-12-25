FROM alpine:3.25

LABEL org.opencontainers.image.title="Batch HEIC to JPG Converter" \
      org.opencontainers.image.description="Batch converts HEIC/HEIF images to JPEG with FFmpeg and ExifTool" \
      org.opencontainers.image.authors="Dmitry Klymenko" \
      org.opencontainers.image.source="https://github.com/Dmitry-Klymenko/ffmpeg-docker-heic2jpg" \
      org.opencontainers.image.licenses="Apache-2.0"

RUN apk add --no-cache coreutils exiftool ffmpeg
COPY --chmod=755 entrypoint.sh /entrypoint.sh

VOLUME ["/input", "/output"]
ENTRYPOINT ["/entrypoint.sh"]
