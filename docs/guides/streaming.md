# Buffering and the network

How the app finds out what the network can carry, and from that picks a video's
quality and how much of it to load ahead. The code is in
[lib/features/streaming/](../../lib/features/streaming/).

## In short

1. When the page of a movie, a series, a season or an episode opens, the app
   times a short download from the server.
2. In the **Automatic** quality, it asks the server for a stream that fits in
   that speed. A video that fits is sent as it is; any other is converted down.
3. It compares the speed with the stream's bitrate. The less the network has to
   spare, the more is loaded ahead.
4. While the video loads, the app keeps learning the speed, so the next one
   often needs no measuring.
5. If the network gets worse while a video plays, Automatic asks for a smaller
   stream before the video stops.

## Which quality

The setting is **Maximum quality** in Settings, and **Quality** in the player's
settings panel. It belongs to the device, not to the user: it depends on the
network the device is on.

| Setting | The most the server may send | When the server cannot convert |
| --- | --- | --- |
| Automatic (the default) | 75 % of the measured speed, at least 420 kbps | The file plays as it is |
| Maximum | no limit | |
| 60 Mbps to 420 kbps | that, whatever the network | The video does not play |

For example, on a 20 Mbps network the limit is 15 Mbps: a 10 Mbps film plays as
it is, and a 40 Mbps one is converted to 15.

- **Speed not known**, or a limit that would pass 1 Gbps: Automatic sets none.
- **Songs:** Automatic never limits them. A fixed limit does.
- **A server that cannot convert:** Jellyfin offers a converted video even to a
  user who is not allowed one, and playing it then fails. So before playing a
  converted video, Automatic asks for the user's permissions, and without that
  one asks for the file as it is.

## While a video plays

Only in Automatic. Changing the quality opens the stream again, and the viewer
sees it, so the app does it only when it pays.

**Down**, when all of these hold:

- less than 15 seconds are loaded ahead
- they run out within 10 seconds, at the pace of the last 10 seconds
- something is still coming in: a network that carries nothing would not carry
  a smaller stream either
- the network is really too slow: a heavy scene in a film it carries on the
  whole does not count (only where the player tells the speed, on Linux and
  Android, and only for a file played as it is)

The new limit is again 75 % of what the network was seen to carry, and at least
about a fifth of the bitrate before. If that is still too much, it goes down
again. A server that cannot convert is asked once, and then the video plays on
as it was.

**Up** only where the video stops anyway:

- at the next video, which measures the network again
- when it is resumed after the connection was lost
- after a pause of a minute or more, if the new limit is at least 1.25 times
  the old one

## How much is loaded

| Network speed ÷ video bitrate | Loaded ahead | Loaded before it plays |
| --- | --- | --- |
| 4 or more | 1 minute | nothing |
| 2 to 4 | 2 minutes | nothing |
| 1.3 to 2 | 5 minutes | 5 seconds |
| under 1.3 | all that fits in memory | 10 seconds |
| not known | 2 minutes | nothing |

For example, a 10 Mbps film on a 15 Mbps network is in the third row.

The speed is not known when measuring failed, or when nothing measured it (a
song played first). The bitrate is not known when the server converts the
video for another reason than its size, such as a format a browser cannot play.

Memory sets a second limit, because seconds say little about size: one minute
of an 80 Mbps film is 600 MB. Whichever limit comes first stops the loading.

| Device | Ahead | Kept behind, to jump back | In all |
| --- | --- | --- | --- |
| Desktop | 240 MB | 60 MB | 300 MB |
| Phone, tablet, browser | 80 MB | 20 MB | 100 MB |
| TV | 48 MB | 16 MB | 64 MB |

These are first values, still to be checked on real phones and TVs.

Nothing goes to disk. media_kit turns mpv's disk cache on, and with it mpv's
limits count only the index of the data, not the data: on a fast network the
whole film was downloaded to `~/.cache/mpv`. The app turns that cache off.

## How the network is measured

**When its page opens.** The app downloads random bytes from the server's
`/Playback/BitrateTest`: 500 kB, then 2 MB, then 10 MB, stopping at the first
download that takes 0.4 seconds. All of it takes 2 seconds at most. If it
fails, the video plays all the same.

A video played from elsewhere, such as **Continue watching** on the home screen,
may have no estimate yet. It is measured then, so in Automatic it can start up
to 2 seconds later. With another quality, the server is asked for the video
meanwhile.

On a fast network this downloads up to 12.5 MB, normally at most once in 10
minutes.

**While a video loads.** On Linux and Android, mpv tells the speed of the data
coming in, once a second. It counts only while the buffer is filling. Once the
buffer is full, data comes in as fast as it is played, which says nothing
about the network.

An estimate holds for 10 minutes, unless the quality had to go down since, and
is kept per server address: the same
server at home and from outside is at the end of two different networks.

Two things are left out:

- **Songs** do not wait for a measurement: they need little, and should start
  at once.
- **Converted videos** teach nothing about the network: they come in as fast
  as the server converts them.

## In a browser

- The app sets the buffer only for converted video, which hls.js plays. A file
  played as it is, the browser loads as it sees fit.
- The network is measured only by that download: a browser does not tell how
  fast a video loads.
- A video never waits for its first seconds to load. Some browsers block sound
  that starts long after the click.

## The classes

The player asks one class, `StreamingAdvisor`, and knows none of the rules. The
classes in `domain/` only decide: they touch neither the network nor the
player, so their tests need neither.

| Class | What it does |
| --- | --- |
| [StreamingAdvisor](../../lib/features/streaming/application/streaming_advisor.dart) | What the player talks to. Holds the current estimate |
| [QualityChoice](../../lib/features/streaming/domain/quality_choice.dart) | What the user picked in Settings |
| [QualityPolicy, QualityLimit](../../lib/features/streaming/domain/quality_policy.dart) | The table in "Which quality", and what it decided |
| [BufferPolicy](../../lib/features/streaming/domain/buffer_policy.dart) | The first table in "How much is loaded" |
| [BufferBudget, BufferPlan](../../lib/features/streaming/domain/buffer_plan.dart) | The memory of each device, and what the policy decided |
| [NetworkProbe](../../lib/features/streaming/data/network_probe.dart) | The download that measures |
| [NetworkMeter](../../lib/features/streaming/application/network_meter.dart) | The speed, from a video that is loading |
| [StreamMonitor](../../lib/features/streaming/application/stream_monitor.dart) | How a playing video holds up, from one look a second |
| [AdaptationPolicy](../../lib/features/streaming/domain/adaptation_policy.dart) | When to go down, and what the network carries then |
| [NetworkEstimateStore](../../lib/features/streaming/data/network_estimate_store.dart) | Keeps the last estimate on the device |

A `QualityLimit` goes to the server in
[playback_repository.dart](../../lib/features/player/data/playback_repository.dart),
which also asks again when the server cannot convert. A `BufferPlan` becomes mpv's options in
[mpv_native.dart](../../lib/features/player/data/mpv_native.dart), and hls.js's
in [mpv_web.dart](../../lib/features/player/data/mpv_web.dart).

## Seeing it work

The [log](development.md#logs) shows the measured speed and what was decided for
each video:

```
INFO [streaming] network: 94.3 Mbps
INFO [player] movie "Test Movie (2020)": directPlay, ... limit 70.7 Mbps, buffer 60 s ahead, at most 240 MB, ...
```

A change while a video plays says why:

```
INFO [streaming] the network carries 5.0 Mbps of 10.0 Mbps: down to 3.7 Mbps
```

The line that starts with `mpv:`, written 5 seconds into a video and then every
30 seconds, has `cache-speed` (in bytes per second, not bits) and
`demuxer-cache-duration` (seconds loaded ahead).

## Changing the numbers

- **The share of the network, and the lowest quality:** `QualityPolicy`.
- **When to go down:** `AdaptationPolicy`; the seconds it judges by, `StreamMonitor`.
- **Seconds, and where each row starts:** `BufferPolicy`.
- **Memory per device:** `BufferBudget`.
- **Size and time of the download:** `JellyfinNetworkProbe`.
- **How long an estimate holds:** `NetworkEstimate.freshFor`.

Update the tables on this page and in the plan too.

## Tests

- [The network, in plain English](../../test/scenarios/player/network.feature)
- [The rules, the measuring and the estimates](../../test/features/streaming/)
- [The quality limit, asked of the server](../../test/features/player/quality_limit_test.dart)
- [A user who may not convert, on a real server](../../test/server/settings_test.dart)
- [The buffer's limits and the speed, in the real mpv](../../integration_test/buffer_test.dart)
