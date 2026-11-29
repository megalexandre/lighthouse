using System;
using MediaBrowser.Common.Plugins;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>
/// Lighthouse, the web app, served by the server it talks to
/// (<see cref="WebAppController"/>). No settings of its own.
/// </summary>
public sealed class Plugin : BasePlugin
{
    /// <summary>The plugin's id; also meta.json's guid (tool/build_plugin.sh).</summary>
    public static readonly Guid PluginId = new("05629df8-627a-4322-acad-1a4a52a81e65");

    /// <inheritdoc />
    public override string Name => "Lighthouse";

    /// <inheritdoc />
    public override Guid Id => PluginId;

    /// <inheritdoc />
    public override string Description => "The Lighthouse client in the browser, at /Lighthouse/.";
}
