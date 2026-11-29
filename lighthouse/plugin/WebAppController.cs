using System;
using System.IO;
using System.Net;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.StaticFiles;
using Microsoft.Net.Http.Headers;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>
/// Serves the web app's files (the plugin's web/ folder) at
/// &lt;server&gt;/Lighthouse/. The page is open to anyone, like the server's
/// own web client: signing in happens in the app, against the server's API.
/// </summary>
[ApiController]
[AllowAnonymous]
[Route("Lighthouse")]
[ApiExplorerSettings(IgnoreApi = true)]
public sealed class WebAppController : ControllerBase
{
    /// <summary>
    /// What tool/build_plugin.sh builds the app with. A server with a base
    /// URL (Networking, e.g. /jellyfin) serves the app under it, so the page
    /// gets the real one when it is served.
    /// </summary>
    private const string BuiltBaseHref = "<base href=\"/Lighthouse/\">";

    private static readonly FileExtensionContentTypeProvider _contentTypes = new();

    private static readonly string _webRoot = Path.Combine(
        Path.GetDirectoryName(typeof(Plugin).Assembly.Location) ?? string.Empty,
        "web");

    /// <summary>A file of the app; the page itself for the folder.</summary>
    /// <param name="path">The file's path inside the app.</param>
    /// <returns>The file, or 404.</returns>
    [HttpGet("{**path}")]
    [HttpHead("{**path}")]
    public ActionResult Get(string? path)
    {
        var pathBase = Request.PathBase.ToUriComponent();
        if (string.IsNullOrEmpty(path))
        {
            // The app's files are relative to the page: /Lighthouse would
            // load them from the server's root.
            if (!(Request.Path.Value ?? string.Empty).EndsWith('/'))
            {
                return Redirect($"{pathBase}/Lighthouse/");
            }

            path = "index.html";
        }

        var root = Path.GetFullPath(_webRoot) + Path.DirectorySeparatorChar;
        var file = Path.GetFullPath(Path.Combine(root, path));
        if (!file.StartsWith(root, StringComparison.Ordinal) || !System.IO.File.Exists(file))
        {
            return NotFound();
        }

        // The app's file names carry no hash (main.dart.js), so a browser
        // must ask every time, or it would mix an old file with a new page
        // after an update. Unchanged files cost a 304 (the ETag).
        Response.Headers.CacheControl = "no-cache";
        if (string.Equals(path, "index.html", StringComparison.Ordinal))
        {
            return Content(Page(System.IO.File.ReadAllText(file), pathBase), "text/html; charset=utf-8");
        }

        var info = new FileInfo(file);
        var etag = new EntityTagHeaderValue($"\"{info.Length:x}-{info.LastWriteTimeUtc.Ticks:x}\"");
        if (!_contentTypes.TryGetContentType(file, out var contentType))
        {
            contentType = "application/octet-stream";
        }

        return PhysicalFile(file, contentType, info.LastWriteTimeUtc, etag, enableRangeProcessing: true);
    }

    /// <summary>
    /// The page with the server's base URL: in its base href, and in a meta
    /// tag that tells the app which server served it (the app's own path
    /// left out), so it need not ask for the address.
    /// </summary>
    private static string Page(string html, string pathBase)
    {
        var server = WebUtility.HtmlEncode(pathBase + "/");
        return html.Replace(
            BuiltBaseHref,
            $"<base href=\"{WebUtility.HtmlEncode(pathBase)}/Lighthouse/\">\n  <meta name=\"jellyfin-server\" content=\"{server}\">",
            StringComparison.Ordinal);
    }
}
