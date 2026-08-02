# gpu-status-dots

Small bash utility for reading GPU memory and temperature from Linux sysfs.

It discovers DRM cards under /sys/class/drm, converts VRAM bytes to MiB and hwmon millidegrees to Celsius, then marks memory or temperature threshold breaches.

```sh
./bin/gpu-status --config config/gpu-status.yml
```

Use --fail-on-threshold in shell prompts or CI checks. Thresholds live in config/gpu-status.yml.

Run ./tests/run.sh for the local test suite.
