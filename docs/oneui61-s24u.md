# Galaxy S24 Ultra One UI 6.1.1 guest fixes

The `oneui61-s24u` package is restricted to the Galaxy S24 Ultra (SM-S928B,
SM8650) running the owner-supplied `S928BXXS4AYB8` Android 14 image on the
Android 17 S24 Ultra profile. It carries two matching Qualcomm display
libraries from that AP and a small Android arm64 launcher for One UI's
`vold.rc`-declared `frigate` control socket. The launcher gives the guest vold
its own listening socket descriptor and never forwards the host's Samsung
socket.

The proprietary libraries are not committed. Extract the matching firmware's
`system_ext` partition from its AP package, then run this from WSL/Linux with
Go installed:

```sh
scripts/stage-oneui61-s24u-fixes.sh /path/to/extracted/system_ext out/overlays_oneui61_s24u_r17
```

The script checks both firmware library hashes before copying them and builds
the launcher for Android arm64. Keep the existing local overlay assets in
`out/overlays_oneui61_s24u_r17`; the script only adds or updates these three
files. The normal S25 APK build embeds the local One UI 6.1.1 package and
checks it against `app-android/packages/oneui61-s24u.sha256`.

The display libraries are mounted into the exact guest's `system_ext/lib64`
overlay before SurfaceFlinger starts. If the system_ext overlay is already
mounted from an older attempt, restart One UI once so the old mount is removed,
then start the updated guest again. A successful build confirms packaging, not
that the phone has completed a boot; confirm that with a fresh OneOS log.
