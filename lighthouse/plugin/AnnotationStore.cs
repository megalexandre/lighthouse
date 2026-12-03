using System;
using System.Collections.Concurrent;
using System.Globalization;
using System.IO;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;
using MediaBrowser.Common.Configuration;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>
/// The book annotations the app keeps on the server: one JSON document per
/// user and book, with a version that goes up by one on every write.
/// </summary>
/// <remarks>
/// Under the server's data folder, not the plugin's: the plugin's folder
/// is named after its version (BasePlugin), so an update would leave the
/// annotations behind. The document is stored as the app sent it: the app
/// owns its format and merges it.
/// </remarks>
public sealed class AnnotationStore
{
    private readonly string _root;

    // One writer per file at a time; a few books' worth, never removed.
    private readonly ConcurrentDictionary<string, SemaphoreSlim> _locks = new(StringComparer.Ordinal);

    /// <summary>Initializes a new instance of the <see cref="AnnotationStore"/> class.</summary>
    /// <param name="paths">The server's paths.</param>
    public AnnotationStore(IApplicationPaths paths)
    {
        _root = Path.Combine(paths.DataPath, "lighthouse", "annotations");
    }

    /// <summary>What a write did.</summary>
    public enum WriteResult
    {
        /// <summary>Written: the version is one more.</summary>
        Written,

        /// <summary>Not written: another write came first.</summary>
        Conflict,
    }

    /// <summary>The user's document for the book, and its version.</summary>
    /// <param name="userId">The user.</param>
    /// <param name="itemId">The book.</param>
    /// <returns>The document (null when there is none yet) and its version (0 then).</returns>
    public async Task<(JsonElement? Data, long Version)> ReadAsync(Guid userId, Guid itemId)
    {
        var file = FileOf(userId, itemId);
        if (!File.Exists(file))
        {
            return (null, 0);
        }

        await using var stream = File.OpenRead(file);
        using var doc = await JsonDocument.ParseAsync(stream).ConfigureAwait(false);
        var version = doc.RootElement.GetProperty("version").GetInt64();
        return (doc.RootElement.GetProperty("data").Clone(), version);
    }

    /// <summary>
    /// Replaces the document, only if it is still at <paramref name="expected"/>
    /// (0: there is none yet).
    /// </summary>
    /// <param name="userId">The user.</param>
    /// <param name="itemId">The book.</param>
    /// <param name="expected">The version the app read.</param>
    /// <param name="data">The new document.</param>
    /// <returns>Whether it was written, and the version after.</returns>
    public async Task<(WriteResult Result, long Version)> WriteAsync(Guid userId, Guid itemId, long expected, JsonElement data)
    {
        var file = FileOf(userId, itemId);
        var gate = _locks.GetOrAdd(file, _ => new SemaphoreSlim(1, 1));
        await gate.WaitAsync().ConfigureAwait(false);
        try
        {
            var (_, current) = await ReadAsync(userId, itemId).ConfigureAwait(false);
            if (current != expected)
            {
                return (WriteResult.Conflict, current);
            }

            var next = current + 1;
            Directory.CreateDirectory(Path.GetDirectoryName(file)!);
            // Written beside it, then renamed: a crash never leaves half a file.
            var part = file + ".part";
            await using (var stream = File.Create(part))
            await using (var writer = new Utf8JsonWriter(stream))
            {
                writer.WriteStartObject();
                writer.WriteNumber("version", next);
                writer.WritePropertyName("data");
                data.WriteTo(writer);
                writer.WriteEndObject();
            }

            File.Move(part, file, overwrite: true);
            return (WriteResult.Written, next);
        }
        finally
        {
            gate.Release();
        }
    }

    /// <summary>Removes everything kept for the user.</summary>
    /// <param name="userId">The user.</param>
    public void DeleteUser(Guid userId)
    {
        var dir = Path.Combine(_root, Name(userId));
        if (Directory.Exists(dir))
        {
            Directory.Delete(dir, recursive: true);
        }
    }

    // Guids formatted by us: never a path separator or "..".
    private string FileOf(Guid userId, Guid itemId) =>
        Path.Combine(_root, Name(userId), Name(itemId) + ".json");

    private static string Name(Guid id) => id.ToString("N", CultureInfo.InvariantCulture);
}
