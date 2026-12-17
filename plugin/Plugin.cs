using System;
using MediaBrowser.Common.Configuration;
using MediaBrowser.Common.Plugins;
using MediaBrowser.Model.Plugins;
using MediaBrowser.Model.Serialization;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>
/// Lighthouse, the web app, served by the server it talks to
/// (<see cref="WebAppController"/>).
/// </summary>
/// <remarks>
/// A <see cref="BasePlugin{TConfigurationType}"/> although it has no
/// settings: on 12.4 only that constructor records the plugin's file and
/// version. A bare <see cref="BasePlugin"/> leaves the file null, and the
/// server then fails (500) every install of the plugin after the first,
/// updates included (PackageController asks CanUninstall).
/// </remarks>
public sealed class Plugin : BasePlugin<BasePluginConfiguration>
{
    /// <summary>The plugin's id; also meta.json's guid (tool/build_plugin.sh).</summary>
    public static readonly Guid PluginId = new("05629df8-627a-4322-acad-1a4a52a81e65");

    /// <summary>Initializes a new instance of the <see cref="Plugin"/> class.</summary>
    /// <param name="applicationPaths">The server's paths.</param>
    /// <param name="xmlSerializer">Reads and writes the (empty) settings.</param>
    public Plugin(IApplicationPaths applicationPaths, IXmlSerializer xmlSerializer)
        : base(applicationPaths, xmlSerializer)
    {
    }

    /// <inheritdoc />
    public override string Name => "Lighthouse";

    /// <inheritdoc />
    public override Guid Id => PluginId;

    /// <inheritdoc />
    public override string Description => "The Lighthouse client in the browser, at /Lighthouse/.";
}
