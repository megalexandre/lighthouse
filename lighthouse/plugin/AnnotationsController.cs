using System;
using System.Globalization;
using System.Text.Json;
using System.Threading.Tasks;
using MediaBrowser.Controller.Net;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>
/// The signed-in user's annotations in a book (bookmarks, highlights and
/// their notes), so every device of theirs sees the same. The user comes from
/// the token, never from the request: nobody reads another's.
/// </summary>
/// <remarks>
/// Writes are conditional (If-Match with the ETag the read gave): a device
/// that read an older version gets 412, reads again, merges and retries,
/// instead of overwriting what another device saved. A book with nothing
/// yet is version "0". Its route is literal, so it wins over
/// <see cref="WebAppController"/>'s catch-all.
/// </remarks>
[ApiController]
[Authorize]
[Route("Lighthouse/Api/Books/{itemId}/Annotations")]
public sealed class AnnotationsController : ControllerBase
{
    /// <summary>The most a book's annotations may take.</summary>
    private const int MaxBytes = 1024 * 1024;

    private readonly AnnotationStore _store;
    private readonly IAuthorizationContext _auth;

    /// <summary>Initializes a new instance of the <see cref="AnnotationsController"/> class.</summary>
    /// <param name="store">Where they are kept.</param>
    /// <param name="auth">Who is asking.</param>
    public AnnotationsController(AnnotationStore store, IAuthorizationContext auth)
    {
        _store = store;
        _auth = auth;
    }

    /// <summary>The user's annotations in the book.</summary>
    /// <param name="itemId">The book.</param>
    /// <returns>The document the app saved (an empty object when none), with its ETag.</returns>
    [HttpGet]
    [ProducesResponseType(StatusCodes.Status200OK)]
    public async Task<ActionResult> Get([FromRoute] Guid itemId)
    {
        var userId = await UserId().ConfigureAwait(false);
        if (userId == Guid.Empty)
        {
            return Unauthorized();
        }

        var (data, version) = await _store.ReadAsync(userId, itemId).ConfigureAwait(false);
        Response.Headers.ETag = Tag(version);
        Response.Headers.CacheControl = "no-store";
        return Content(data?.GetRawText() ?? "{}", "application/json; charset=utf-8");
    }

    /// <summary>Replaces the user's annotations in the book.</summary>
    /// <param name="itemId">The book.</param>
    /// <param name="data">The new document: a JSON object.</param>
    /// <returns>204 with the new ETag; 412 when another write came first; 428 without If-Match.</returns>
    [HttpPut]
    [RequestSizeLimit(MaxBytes)]
    [ProducesResponseType(StatusCodes.Status204NoContent)]
    [ProducesResponseType(StatusCodes.Status412PreconditionFailed)]
    [ProducesResponseType(StatusCodes.Status428PreconditionRequired)]
    public async Task<ActionResult> Put([FromRoute] Guid itemId, [FromBody] JsonElement data)
    {
        var userId = await UserId().ConfigureAwait(false);
        if (userId == Guid.Empty)
        {
            return Unauthorized();
        }

        if (data.ValueKind != JsonValueKind.Object)
        {
            return BadRequest("expected a JSON object");
        }

        // Without it a write would overwrite blindly: required.
        var ifMatch = Request.Headers.IfMatch.ToString();
        if (!TryVersion(ifMatch, out var expected))
        {
            return StatusCode(StatusCodes.Status428PreconditionRequired);
        }

        var (result, version) = await _store.WriteAsync(userId, itemId, expected, data).ConfigureAwait(false);
        Response.Headers.ETag = Tag(version);
        return result == AnnotationStore.WriteResult.Written
            ? NoContent()
            : StatusCode(StatusCodes.Status412PreconditionFailed);
    }

    private async Task<Guid> UserId() =>
        (await _auth.GetAuthorizationInfo(Request).ConfigureAwait(false)).UserId;

    private static string Tag(long version) =>
        "\"" + version.ToString(CultureInfo.InvariantCulture) + "\"";

    private static bool TryVersion(string tag, out long version)
    {
        version = 0;
        var trimmed = tag.Trim();
        return trimmed.Length > 2
            && trimmed[0] == '"'
            && trimmed[^1] == '"'
            && long.TryParse(trimmed.AsSpan(1, trimmed.Length - 2), NumberStyles.None, CultureInfo.InvariantCulture, out version);
    }
}
