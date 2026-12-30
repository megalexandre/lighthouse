# Getting started

Lighthouse runs on Linux, Android and in the browser. Download it from the
[latest release](https://github.com/megalexandre/lighthouse/releases/latest).

## Linux

Download `Lighthouse-<version>-x86_64.AppImage`, make it executable and run
it:

```sh
chmod +x Lighthouse-*-x86_64.AppImage
./Lighthouse-*-x86_64.AppImage
```

It is a single file that runs on most 64-bit Linux desktops, with nothing
else to install.

## In the browser

Install the Lighthouse plugin on your Jellyfin server, and the app opens at
`<your server>/Lighthouse/`. This needs a server administrator:

1. In Jellyfin, go to **Dashboard → Plugins → Repositories** and add:

   ```
   https://github.com/megalexandre/lighthouse/releases/latest/download/manifest.json
   ```

2. Install **Lighthouse** from the plugin catalogue, then restart the
   server.
3. Open `<your server>/Lighthouse/`, for example
   `http://192.168.1.10:8096/Lighthouse/`.

New versions show up as plugin updates. To serve the web app from a web
server of your own instead, see [releasing](releasing.md#web).

## Android

We'll arrive at the store at some point. Until then, download
`Lighthouse-<version>-android-arm64.apk` on your phone or tablet and open
it. Android asks you to allow installing apps from your browser or file
manager the first time.




## Next

Sign in with your Jellyfin user, then:

- [Home and browsing](browsing.md): find what to watch or read.
- [Video player](player.md): the controls and keys.
- [Series](series.md) and [Books](books.md).
