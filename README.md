# ffmpeg-docker-heic2jpg
A docker container to batch convert heic to jpg

Latest image is at [https://hub.docker.com/repository/docker/dmitryklymenko/ffmpeg-docker-heic2jpg] https://hub.docker.com/repository/docker/dmitryklymenko/ffmpeg-docker-heic2jpg

To push into dockerhub use;

```
docker build -t IMAGENAME .
docker push IMAGENAME
```
where image name could be: dmitryklymenko/ffmpeg-docker-heic2jpg

Container expects two volumes: /input and /output and will scan /input for HEIC files recursively and will convert them into the same directory structure in the /output volume.
You can run container like this
```
/usr/local/bin/docker run --rm -c 0 --name=ffmpeg-docker-heic2jpg-instance1 -v '/volume1/heic-photos':/input -v /volume2/tmp/converted-to-jpg:/output dmitryklymenko/ffmpeg-docker-heic2jpg -n > /volume2/path-to-log-file.log
```

## JPEG quality and deployment

`JPEG_QUALITY` defaults to `2` (high quality; FFmpeg scale 1–31, lower is better). Existing outputs are not regenerated. New outputs are decoded for validation before publication. Selected capture metadata and GPS are copied; metadata warnings are reported separately. Orientation is normalized after FFmpeg autorotation. HDR and wide-gamut fidelity require separate verification.

Build and publish from a Docker Buildx-enabled workstation:

```sh
docker login
docker buildx build --pull --no-cache --platform linux/amd64,linux/arm64 -t dmitryklymenko/ffmpeg-docker-heic2jpg:latest --push .
```

On Synology, pull before the next scheduled conversion:

```sh
sudo docker pull dmitryklymenko/ffmpeg-docker-heic2jpg:latest
```

Mount `/input` read-only (`:ro`) and `/output` writable. Use `--user UID:GID` if the mounted directories permit that identity to read and write.

## Stable dependencies

The image follows the latest stable Alpine release and its packaged FFmpeg. It does not use Alpine edge or FFmpeg development snapshots. Rebuild with `--pull --no-cache` to refresh dependencies. Existing images do not update automatically.
