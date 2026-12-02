# Media for the development server only

Mounted read-only at `/dev-media` in the dev container's `jellyfin` service
(`$JELLYFIN_URL`), never in the test server's: real books and media to try
the app with by hand, without changing the generated fixtures the tests
count on. `tool/dev_server.sh` adds `/dev-media/books` to the dev server's
Books library.

What is put here stays out of git (see `.gitignore`): only public-domain or
freely licensed files, each with where it came from below.

| File | Source | Rights |
| --- | --- | --- |
| `books/Lewis Carroll/Alice's Adventures in Wonderland/Alice's Adventures in Wonderland.epub` | [Public Domain Library](https://publicdomainlibrary.org/en/books/alice-s-adventures-in-wonderland), 2025-03-05 edition | Text (1865) and art (Tenniel's illustrations, Shishkin's cover painting) in the public domain; the edition's own work dedicated under CC0 1.0; fonts League Gothic and TASA Orbiter under the SIL OFL |
