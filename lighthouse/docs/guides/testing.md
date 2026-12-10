# Tests

The test layers, the test server, the API contract and the test media.

Every phase is done only when `tool/check.sh` passes. It runs four layers:

| Layer | Where | Needs | Command |
| --- | --- | --- | --- |
| Unit | `test/` | nothing | `flutter test --exclude-tags server` |
| Widget | `test/` | nothing (fake API through Riverpod overrides) | same |
| API client vs real server | `test/server/` (tag `server`) | test server | `flutter test --tags server test/server` |
| App integration | `integration_test/` | test server, Xvfb | `xvfb-run -a flutter test integration_test -d linux` |

`tool/check.sh --fast` skips the last two. `tool/check.sh --only g1,g2` runs
some groups only (`static`, `server`, `linux`, `web`, `plugin`): CI runs
them in parallel jobs, the release checks (profile, web `--profile`, the
AppImage and zips) only on pull requests, `main` and tags. Integration
tests run all in one app per mode (`tool/all_in_one.sh`): one build
instead of one per file.

Locally, after code generation, format and analysis, `check.sh` runs the
unit tests, the server tests and the integration tests side by side
(they share only the test server, where every test makes its own user),
each into `build/check/<group>.log`: a failed group's log is printed at
the end. The Linux and web integration runs go one after the other: both
build into `build/flutter_assets`, and side by side the web one served
the Linux build's shader. The plugin's end-to-end test runs last, alone
(it restarts the server). `LIGHTHOUSE_CHECK_SERIAL=1 tool/check.sh` runs
them one by one, output as it comes, for a failure that only shows side
by side.

Coverage: with `LIGHTHOUSE_COVERAGE=1`, the unit and widget tests also
write `coverage/lcov.info`. CI's job `checks` sets it and sends the file to
[Codecov](https://app.codecov.io/github/megalexandre/lighthouse), which
comments on pull requests without failing them. `codecov.yml`, at the
repository's root, leaves the generated code out. The server and
integration tests are not measured.

## The test server

`jellyfin-test` (http://jellyfin-test:8096, in `$JELLYFIN_TEST_URL`) is a
second Jellyfin 12.4 that only the tests use. Its settings live in memory,
so each restart starts from an empty server. The tests set it up
themselves through `packages/jellyfin_test_server`:

- `TestServer.start()` runs the setup wizard (admin / admin-password),
  creates the Movies, Shows and Music libraries over `fixtures/media`
  (no internet metadata), and waits for the scan. It is idempotent.
- `server.createUser()` gives a test its own user, so watch progress and
  played state never leak between tests. Delete it in `addTearDown`.

## API contract

The API client is hand-written (only the endpoints the app uses). Every
endpoint and the JSON fields it sends and reads are listed in
`lib/api/contract.dart`; the field lists come from the models themselves
(json_serializable's field maps). `test/server/contract_test.dart` checks
the list against the test server's `/api-docs/openapi.json`. **When you add
an API call, add it to `apiContract`.**

## Test media

`fixtures/media` (~800 KB, committed) comes from `tool/gen_fixtures.sh`
(ffmpeg, byte-for-byte reproducible): a movie with two audio tracks
(eng, por) and embedded + external subtitles, a HEVC 10-bit movie, a show
with three episodes, a two-track album, and three small books (a 5-page
PDF, a 5-page comic, a 3-chapter EPUB; `tool/gen_books.py`, Python
standard library only). If you change it, update `Fixtures` in
`packages/jellyfin_test_server`. The script empties the folder in place:
the servers bind-mount it, so it must never be deleted and recreated.
