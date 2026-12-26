# Buffering and the network

How the app decides how much of a video to load ahead, and how it finds out
what the network can carry. The code is in
[lib/features/streaming/](../../lib/features/streaming/).

## In short

1. Before a video plays, the app times a short download from the server.
2. It compares that speed with the video's bitrate. The less the network has
   to spare, the more is loaded ahead.
3. While the video loads, the app keeps learning the speed, so the next one
   often needs no measuring.

The app does not change the quality by itself yet. That comes next, in phases
R3 and R4 of [the plan](../PLAN.md) (in Portuguese).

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
video.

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

**Before a video.** The app downloads random bytes from the server's
`/Playback/BitrateTest`: 500 kB, then 2 MB, then 10 MB, stopping at the first
download that takes 0.4 seconds. All of it takes 2 seconds at most, and runs
beside the request for the video. If it fails, the video plays all the same.

**While a video loads.** On Linux and Android, mpv tells the speed of the data
coming in, once a second. It counts only while the buffer is filling. Once the
buffer is full, data comes in as fast as it is played, which says nothing
about the network.

An estimate holds for 10 minutes and is kept per server address: the same
server at home and from outside is at the end of two different networks.

Two things are left out:

- **Songs** do not wait for a measurement: they need little, and should start
  at once.
- **Converted videos** teach nothing about the network: they come in as fast
  as the server converts them.

## In a browser

- The app sets the buffer only for converted video, which hls.js plays. A file
  played as it is, the browser loads as it sees fit.
- The network is measured only before a video: a browser does not tell how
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
| [BufferPolicy](../../lib/features/streaming/domain/buffer_policy.dart) | The first table above |
| [BufferBudget, BufferPlan](../../lib/features/streaming/domain/buffer_plan.dart) | The memory of each device, and what the policy decided |
| [NetworkProbe](../../lib/features/streaming/data/network_probe.dart) | The download before a video |
| [NetworkMeter](../../lib/features/streaming/application/network_meter.dart) | The speed, from a video that is loading |
| [NetworkEstimateStore](../../lib/features/streaming/data/network_estimate_store.dart) | Keeps the last estimate on the device |

A `BufferPlan` becomes mpv's options in
[mpv_native.dart](../../lib/features/player/data/mpv_native.dart), and hls.js's
in [mpv_web.dart](../../lib/features/player/data/mpv_web.dart).

## Seeing it work

The [log](development.md#logs) shows the measured speed and what was decided for
each video:

```
INFO [streaming] network: 94.3 Mbps
INFO [player] movie "Test Movie (2020)": directPlay, ... buffer 60 s ahead, at most 240 MB, ...
```

The line that starts with `mpv:`, written 5 seconds into a video and then every
30 seconds, has `cache-speed` (in bytes per second, not bits) and
`demuxer-cache-duration` (seconds loaded ahead).

## Changing the numbers

- **Seconds, and where each row starts:** `BufferPolicy`.
- **Memory per device:** `BufferBudget`.
- **Size and time of the download:** `JellyfinNetworkProbe`.
- **How long an estimate holds:** `NetworkEstimate.freshFor`.

Update the tables on this page and in the plan too.

## Tests

- [The network, in plain English](../../test/scenarios/player/network.feature)
- [The rules, the measuring and the estimates](../../test/features/streaming/)
- [The limits and the speed, in the real mpv](../../integration_test/buffer_test.dart)
