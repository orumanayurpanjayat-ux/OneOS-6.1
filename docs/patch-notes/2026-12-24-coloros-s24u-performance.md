# ColorOS performance on Galaxy S24 Ultra

## Changes

- The existing ColorOS URCC bridge remains the Samsung HyPer accelerator. It was
  already registered and active in the supplied session. Its Adreno-specific
  boost levels remain in place; thermal checks now include readable host
  `skin` thermal zones as well as the battery sensor. Bridge stats report the
  raw battery and skin readings so the next run can confirm sensor units and
  thresholds.
- The S24 Ultra ColorOS CPU heat cap starts at 42/45/48 °C skin, using 80/65/50%
  CPU ceilings. The supplied 0.5.79 run recorded 42.6 °C skin while CPU policy
  ceilings were still at their hardware maximum. Other phone and guest pairs
  retain the existing 45/47/50 °C curve. Saved host ceilings are preserved when
  Battery Saver is on or the power state is unknown, and restored safely on
  return.
- The S24 Ultra ColorOS GPU thermal worker only starts when its existing
  Samsung GPU controls and a readable GPU-typed thermal zone (or Samsung's GPU
  thermal node) are present. It takes the hottest valid GPU/gpuss zone, limits
  at its configured 70/75/80 °C steps, yields if another controller changes the
  saved GPU ceiling, and restores only a limit it still owns. GPU temperature
  units and those thresholds still need validation on the phone.
- ColorOS 17's app process pool reads `sys.usap.enable` as well as the AOSP
  `dalvik.vm.usap_pool_enabled` property. Both are enabled before the guest
  zygote starts for this profile, with the image's pool sizes left unchanged
  and both properties restored on return.
- The boot-profile helper removes duplicate jar basenames from profman's APK
  and dex-location argument pairs while preserving the original class path.
  This targets the logged `/system/framework/framework-nfc.jar` and NFC APEX
  basename collision; it does not change zygote's `BOOTCLASSPATH`.

## Deliberately unchanged

The S24 Ultra-specific 1000 ms idle-timer override and alternate SurfaceFlinger
phase durations were removed pending a controlled benchmark. The log showed no
active idle timer, so setting one could change refresh downshift behavior. The
auto-latch property is already Android's default. Existing shared timing values
and UI dexopt remain intact.

## Validation still needed

The supplied run reported 120 Hz panel mode and 2 janky frames in 117 sampled
Settings frames (median 10 ms, p90 14 ms, p99 73 ms). That short sample does not
establish sustained 120 fps. Compare native 1440×3120 runs at the same refresh
rate, workload, charging state, ambient temperature, and starting skin
temperature. Record frame timelines and CPU/GPU min/max values during launches
and scrolls while the thermal cap is active. Verify USAP workers and sockets,
GPU telemetry units, thermal recovery, and restoration after returning to One
UI before treating these changes as measured wins.
