FROM alpine:latest

LABEL org.opencontainers.image.title="Batch HEIC to JPG Converter" \
      org.opencontainers.image.description="Batch converts HEIC/HEIF images to JPEG with FFmpeg and ExifTool" \
      org.opencontainers.image.authors="Dmitry Klymenko" \
      org.opencontainers.image.source="https://github.com/Dmitry-Klymenko/ffmpeg-docker-heic2jpg" \
      org.opencontainers.image.licenses="MIT"

RUN apk add --no-cache coreutils findutils grep exiftool ffmpeg
RUN ffmpeg -version && grep --version && mv --version && \
    printf 'test.HEIC\0' | grep -Eiz '\.heic$' >/dev/null

COPY LICENSE /usr/local/share/licenses/ffmpeg-docker-heic2jpg/LICENSE
COPY --chmod=755 entrypoint.sh /entrypoint.sh
RUN /bin/sh -n /entrypoint.sh

VOLUME ["/input", "/output"]
ENTRYPOINT ["/entrypoint.sh"]
