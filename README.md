# HEIC to JPEG — Docker batch converter

Recursively convert HEIC and HEIF photos to high-quality JPEGs using FFmpeg and ExifTool. Designed for photo archives, NAS devices and Plex libraries that need JPEG copies while retaining the original files.

**Docker Hub:** [dmitryklymenko/ffmpeg-docker-heic2jpg](https://hub.docker.com/r/dmitryklymenko/ffmpeg-docker-heic2jpg) · [Image tags](https://hub.docker.com/r/dmitryklymenko/ffmpeg-docker-heic2jpg/tags)

## Features

- Recursive, case-insensitive HEIC/HEIF discovery; preserves directory structure.
- High-quality JPEG encoding by default, at the decoded image resolution.
- Copies selected capture dates, camera settings, GPS and descriptive metadata; preserves filesystem timestamps.
- FFmpeg autorotation with normalized EXIF orientation.
- Validates newly converted images before publishing them atomically.
- Skips existing outputs without overwriting them; safe to rerun.
- Reports conversion failures and metadata warnings separately.
- Supports Linux AMD64 (including Intel Synology NAS) and ARM64 (including Apple Silicon via Docker Desktop).

## Quick start

```sh
docker pull dmitryklymenko/ffmpeg-docker-heic2jpg:latest

docker run --rm \
  -v /path/to/originals:/input:ro \
  -v /path/to/jpeg-library:/output \
  dmitryklymenko/ffmpeg-docker-heic2jpg:latest
```

Use separate input and output directories. Mount the originals read-only and ensure the output directory is writable. Point Plex at the JPEG output directory.

## Configuration

| Environment variable | Default | Description |
| --- | --- | --- |
| `INPUT_PATH` | empty | Optional subdirectory relative to `/input`. |
| `INPUT_REGEX` | `\.(heic\|heif)$` | Case-insensitive extended regex applied to relative file paths. |
| `OUTPUT_EXT` | `jpg` | Output extension without a dot; other formats depend on FFmpeg support. |
| `JPEG_QUALITY` | `2` | FFmpeg JPEG quality scale 1–31; lower is better. |
| `PROCESS_NICE` | `10` | Lower CPU scheduling priority for conversion and metadata copying. |

Example: convert only the `2026` subdirectory at maximum JPEG quality:

```sh
docker run --rm \
  -e INPUT_PATH=2026 -e JPEG_QUALITY=1 \
  -v /path/to/originals:/input:ro \
  -v /path/to/jpeg-library:/output \
  dmitryklymenko/ffmpeg-docker-heic2jpg:latest
```

Additional FFmpeg output options can be passed after the image name. For example, `-q:v 1` overrides the default quality. If needed, use `--user UID:GID` with suitable permissions on both mounts.

## Synology NAS / scheduled tasks

Run from SSH or DSM Task Scheduler with an account permitted to use Docker. Adjust the example paths:

```sh
set -e
/usr/local/bin/docker pull dmitryklymenko/ffmpeg-docker-heic2jpg:latest
/usr/local/bin/docker run --rm \
  --name heic2jpg \
  -v /volume1/heic-photos:/input:ro \
  -v /volume2/converted-photos:/output \
  dmitryklymenko/ffmpeg-docker-heic2jpg:latest
```

Capture stdout and stderr in the scheduler log or redirect both with `> /path/to/conversion.log 2>&1`. Avoid overlapping scheduled runs. The process returns a nonzero exit code for conversion or fatal processing errors; metadata-copy failures are warnings.

## Stable FFmpeg updates and publishing

The Dockerfile follows `alpine:latest` and installs FFmpeg from Alpine's stable package repositories. This provides the latest compatible packaged release at build time, not necessarily the newest upstream FFmpeg release. No edge or nightly repositories are used.

To build and publish a fresh multi-architecture image (requires Docker Buildx and Docker Hub credentials):

```sh
git clone https://github.com/Dmitry-Klymenko/ffmpeg-docker-heic2jpg.git
cd ffmpeg-docker-heic2jpg
docker login
docker buildx build \
  --pull --no-cache \
  --platform linux/amd64,linux/arm64 \
  -t dmitryklymenko/ffmpeg-docker-heic2jpg:latest \
  --push .
```

For an existing checkout, run `git pull` before rebuilding. Images are immutable after building; dependency updates require a rebuild and publication, followed by a pull on the target machine. Automated publishing is not currently configured.

Verify the published architectures and installed FFmpeg version:

```sh
docker buildx imagetools inspect dmitryklymenko/ffmpeg-docker-heic2jpg:latest
docker run --rm --entrypoint ffmpeg \
  dmitryklymenko/ffmpeg-docker-heic2jpg:latest -version
```

## Limitations

- JPEG is lossy; HDR, wide-gamut colour and auxiliary HEIF images are not guaranteed to be preserved. Keep the original HEIC files.
- Only selected metadata is copied, including GPS where available. Consider location privacy before sharing converted photos.
- Existing JPEGs are skipped, not validated or regenerated. Use a fresh output directory to reconvert at a different quality.
- Files with the same relative basename but different source extensions can map to the same output; the first successful output is retained.
- Build-time checks cover dependency availability, GNU grep and shell syntax; automated real-photo regression tests are not yet configured.

## License

The original code and documentation in this repository are available under the [MIT License](LICENSE). Previously distributed versions retain their original licence terms.

### Third-party software

This project packages and uses the following independent open-source tools. Their own licences and copyright notices apply; the MIT licence does not relicense them or the complete container image.

| Component | Purpose | Licence information |
| --- | --- | --- |
| [FFmpeg](https://ffmpeg.org/) | Image decoding, JPEG encoding and validation | [LGPL/GPL depending on build configuration](https://ffmpeg.org/legal.html) |
| [ExifTool](https://exiftool.org/) | Metadata extraction and copying | [Same terms as Perl (Artistic License or GPL)](https://exiftool.org/) |
| [Alpine Linux](https://alpinelinux.org/) | Container base operating system | [Individual package licences](https://pkgs.alpinelinux.org/packages) |
| [BusyBox](https://busybox.net/) | Shell and base utilities | [GPL-2.0](https://busybox.net/license.html) |
| [GNU Coreutils](https://www.gnu.org/software/coreutils/) | File and process utilities | GPL-3.0-or-later |
| [GNU Findutils](https://www.gnu.org/software/findutils/) | Recursive file discovery | GPL-3.0-or-later |
| [GNU Grep](https://www.gnu.org/software/grep/) | Filename filtering | GPL-3.0-or-later |

Additional libraries and transitive dependencies retain their respective licences. Exact package versions and licence declarations depend on the image build. Inspect them with `apk info -v`, `apk info -L` (installed files), `apk info -a` (package details) and `ffmpeg -L` (FFmpeg licence).

Redistributors of the container image must comply with applicable third-party licence obligations, including corresponding source availability where required. This list is an acknowledgement, not a complete dependency inventory or a substitute for those obligations.

Thanks to the maintainers and contributors of these projects.
