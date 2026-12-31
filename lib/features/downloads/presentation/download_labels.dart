import 'package:material_ui/material_ui.dart';

import '../../../l10n/file_size.dart';
import '../../../l10n/l10n.dart';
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

IconData downloadIcon(Download download) => switch (download.stage) {
  DownloadStage.done => Icons.download_done,
  DownloadStage.paused => Icons.pause_circle_outline,
  DownloadStage.failed => Icons.error_outline,
  DownloadStage.queued => switch (download.activity) {
    Activity.waitingForWifi => Icons.wifi_off,
    Activity.waiting => Icons.schedule,
    Activity.running => Icons.downloading,
  },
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
