import 'package:material_ui/material_ui.dart';

import '../../../api/models/base_item_dto.dart';
import '../../../l10n/file_size.dart';
import '../../../l10n/l10n.dart';
import '../application/group_downloads.dart';
import '../data/download.dart';

/// How a download is, in a few words: "In queue", "Downloading · 42%".
String downloadLabel(Download download, AppLocalizations l10n) =>
    switch (download) {
      Download(stage: DownloadStage.done) => l10n.downloaded,
      Download(stage: DownloadStage.paused) => l10n.downloadPaused,
      Download(stage: DownloadStage.failed) => l10n.downloadFailed,
      Download(activity: Activity.waitingForWifi) => l10n.downloadWaitingWifi,
      Download(activity: Activity.waiting) => l10n.downloadWaiting,
      Download(progress: final double progress) => l10n.downloadPercent(
        (progress * 100).floor(),
      ),
      _ => l10n.downloadRunning,
    };

IconData downloadIcon(Download download) =>
    _iconOf(download.stage, download.activity);

IconData _iconOf(DownloadStage stage, Activity activity) => switch (stage) {
  DownloadStage.done => Icons.download_done,
  DownloadStage.paused => Icons.pause_circle_outline,
  DownloadStage.failed => Icons.error_outline,
  DownloadStage.queued => switch (activity) {
    Activity.waitingForWifi => Icons.wifi_off,
    Activity.waiting => Icons.schedule,
    Activity.running => Icons.downloading,
  },
};

/// How the downloads of a group are: "Download", "Downloading · 3 of 10",
/// "10 downloaded". Not "Downloaded": the server may have more of it.
String groupLabel(GroupStatus status, AppLocalizations l10n) {
  if (status.wanted == 0) return l10n.download;
  final how = switch (status.stage) {
    DownloadStage.done => null,
    DownloadStage.paused => l10n.downloadPaused,
    DownloadStage.failed => l10n.downloadFailed,
    DownloadStage.queued => switch (status.activity) {
      Activity.running => l10n.downloadRunning,
      Activity.waitingForWifi => l10n.downloadWaitingWifi,
      Activity.waiting => l10n.downloadWaiting,
    },
  };
  return how == null
      ? l10n.downloadGroupHere(status.here)
      : [
          how,
          l10n.downloadGroupProgress(status.here, status.wanted),
        ].join(' · ');
}

IconData groupIcon(GroupStatus status) => status.wanted == 0
    ? Icons.download
    : _iconOf(status.stage, status.activity);

/// "3 episodes", "12 songs", "4 volumes".
String groupCount(BaseItemKind type, int count, AppLocalizations l10n) =>
    switch (type) {
      BaseItemKind.musicAlbum => l10n.songCount(count),
      BaseItemKind.folder => l10n.bookVolumes(count),
      _ => l10n.episodeCount(count),
    };

/// What went wrong, and what to do about it.
String problemText(DownloadProblem problem, AppLocalizations l10n) =>
    switch (problem) {
      DownloadProblem.noSpace => l10n.downloadFailedNoSpace,
      DownloadProblem.refused => l10n.downloadFailedRefused,
      DownloadProblem.gone => l10n.downloadFailedGone,
      DownloadProblem.incomplete => l10n.downloadFailedIncomplete,
      DownloadProblem.other => l10n.downloadFailedOther,
    };

/// The button that starts a download, with the file's size when known.
String downloadOffer(int? size, AppLocalizations l10n) =>
    size == null ? l10n.download : l10n.downloadSized(fileSize(size, l10n));
