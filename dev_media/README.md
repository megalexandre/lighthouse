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
| `shows/Caminandes/` S01E01 and E03 | Wikimedia Commons: [Llama Drama](https://commons.wikimedia.org/wiki/File:Caminandes-_Llama_Drama_-_Short_Movie.ogv), [Llamigos](https://commons.wikimedia.org/wiki/File:Caminandes_3_-_Llamigos_-_Blender_Animated_Short.webm) | (CC) Blender Foundation, CC BY 3.0 |
| `shows/Caminandes/` S01E02 | Wikimedia Commons: [Gran Dillama](https://commons.wikimedia.org/wiki/File:Caminandes_-_Gran_Dillama_-_Blender_Foundation%27s_new_Open_Movie.webm) | (CC) Blender Foundation, CC BY-SA 3.0 |
| `movies/Big Buck Bunny (2008)/` | [download.blender.org](https://download.blender.org/demo/movies/BBB/) | (CC) Blender Foundation, peach.blender.org, CC BY 3.0 |

The posters and backdrops beside them are frames of the same films, and the
`.nfo` files are ours. These are not added by `tool/dev_server.sh`: add
`/dev-media/shows` and `/dev-media/movies` to the Shows and Movies
libraries in the server's dashboard.
