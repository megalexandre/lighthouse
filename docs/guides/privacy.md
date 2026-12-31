# Privacy policy

[Leia em português](privacy.pt-BR.md)

*Lighthouse app for Android, Linux and the browser. Last updated: December
31, 2026.*

Lighthouse is a free, open source client for Jellyfin servers, developed by
Alexandre Bezerra de Queiroz ("we" in this policy). **We collect no data about
you.** The app has no ads, no analytics and no crash reports, and we run no
server that it talks to.

The app connects to the Jellyfin server whose address you type in. That
server belongs to you or to someone you know, not to us.

## What the app sends to your Jellyfin server

To work, the app sends the server:

- **Your username and password**, when you sign in. The app does not store
  the password: it keeps the access token the server answers with.
- **This device's name** (as set in Android's settings, or the computer's or
  browser's name), a random identifier made for this installation, and the
  app's version. The server lists them among its devices.
- **What you do in the app**: what you browse, search for and play, where you
  stopped in a video or a book, and what you mark as watched or read.
- **Your bookmarks, highlights and written notes in books**, when the server
  has the Lighthouse plugin.

As with any connection, the server also sees your IP address. What it keeps,
and for how long, is up to whoever runs it: ask them about that data, or to
delete it.

**Connection security:** with an `https://` address, everything goes
encrypted. The app also accepts `http://` addresses, common on home networks.
Those are not encrypted, and someone on the same network could read what is
sent, your password included. Prefer `https://`, above all away from home.

## What stays on your device

- The server's address, your username and the access token. On Android they
  are encrypted.
- Your preferences, and the last measured speed of the network to the server.
- Books you opened, so they open again without downloading.
- What you download: the files, with their pictures, subtitles and details, for
  as long as you keep them.
- What you watch, listen to and read without a connection: where you stopped
  and when, until the app can tell your server.
- Your bookmarks, highlights, notes and voice notes.
- On Android and Linux, a technical log, to investigate problems. Passwords
  and access tokens are removed from it, but it can hold the server's address
  and what the app asked it for, searches included. It is never sent to
  anyone: it leaves the device only if you copy it.

**Android backup:** if backup is turned on in Android's settings, Google may
keep a copy of the app's files in your Google account. That includes your
preferences, bookmarks, highlights, notes and voice notes. The access token,
the installation's identifier, the log and your downloads are left out. You can
turn backup off in Android's settings.

## Microphone

The app uses the microphone only while you record a voice note in a book, and
asks for permission the first time. Recordings are not sent to us or to your
Jellyfin server. You can take the permission back in the system's settings;
everything else keeps working.

## Notifications

On Android, a notification shows how a download is going. The app asks for
permission at the first download. Without it, downloads work all the same.

## Sharing

When you share a passage of a book, the image and its text go to the app you
choose. From then on, that app's privacy policy applies.

## Other services

- **Google Play:** if you install the app from there, Google handles data
  about the installation and may show us statistics and crash reports, under
  [Google's privacy policy](https://policies.google.com/privacy).
- **In the browser:** for characters its own fonts lack (Japanese, for
  example), the web version may download a font from Google Fonts, which then
  sees your IP address.
- **This documentation site**, apart from the app, counts visits with Google
  Analytics, with cookies only if you allow them.

We sell no data and share none with third parties.

## Deleting your data

- **On the device:** clear the app's data in the system's settings, or
  uninstall it. On Linux, delete the app's folders too. In the browser, clear
  the site's data. Signing out deletes the access token, but keeps your
  preferences, notes and the books you opened; the app asks whether to keep
  your downloads. You can also remove them at any time, in Downloads.
- **On the server:** ask whoever runs it. The app creates no accounts.
- **In Android's backup:** delete it in your Google account's settings.

## Children

The app is not directed at children, and we collect no data from anyone, of
any age.

## Changes

A new version of this policy is published on this page, with a new date. Its
[history](https://github.com/megalexandre/lighthouse/commits/main/docs/guides/privacy.md)
is public.

## Contact

Questions about privacy:
[open an issue on GitHub](https://github.com/megalexandre/lighthouse/issues).
Issues are public, so leave personal data out of them. On Google Play, you can
also write to the developer's address on the app's page.

Lighthouse is an independent project, not affiliated with or endorsed by the
Jellyfin project.
