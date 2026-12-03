using System.IO;
using System.Threading.Tasks;
using Jellyfin.Data.Events.Users;
using MediaBrowser.Controller;
using MediaBrowser.Controller.Events;
using MediaBrowser.Controller.Plugins;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Jellyfin.Plugin.Lighthouse;

/// <summary>The plugin's services, for the server's container.</summary>
public sealed class ServiceRegistrator : IPluginServiceRegistrator
{
    /// <inheritdoc />
    public void RegisterServices(IServiceCollection serviceCollection, IServerApplicationHost applicationHost)
    {
        serviceCollection.AddSingleton<AnnotationStore>();
        serviceCollection.AddScoped<IEventConsumer<UserDeletedEventArgs>, UserDeletedConsumer>();
    }
}

/// <summary>
/// Removes a deleted user's annotations: 12.4 gives a deleted user's id to
/// the next user it creates, who would otherwise find them.
/// </summary>
public sealed class UserDeletedConsumer : IEventConsumer<UserDeletedEventArgs>
{
    private readonly AnnotationStore _store;
    private readonly ILogger<UserDeletedConsumer> _logger;

    /// <summary>Initializes a new instance of the <see cref="UserDeletedConsumer"/> class.</summary>
    /// <param name="store">Where the annotations are kept.</param>
    /// <param name="logger">The server's log.</param>
    public UserDeletedConsumer(AnnotationStore store, ILogger<UserDeletedConsumer> logger)
    {
        _store = store;
        _logger = logger;
    }

    /// <inheritdoc />
    public Task OnEvent(UserDeletedEventArgs eventArgs)
    {
        try
        {
            _store.DeleteUser(eventArgs.Argument.Id);
        }
        catch (IOException e)
        {
            _logger.LogWarning(e, "Could not remove a deleted user's annotations");
        }

        return Task.CompletedTask;
    }
}
