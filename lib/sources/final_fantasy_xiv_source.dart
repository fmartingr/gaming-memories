import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/app_settings.dart';
import '../services/capture_date.dart';
import '../services/folder_access_service.dart';
import '../services/library_scanner.dart';
import '../services/media_importer.dart';
import '../services/source_paths.dart';
import 'screenshot_source.dart';
import 'steam_source.dart';

/// Imports the screenshots the game writes itself. Captures taken with the
/// Steam overlay belong to the Steam source.
class FinalFantasyXivSource
    with SingleFolderRequirement
    implements FolderBackedScreenshotSource {
  const FinalFantasyXivSource({
    this.importer = const MediaImporter(),
    this.sourcePaths = const SourcePathResolver(),
  });

  final MediaImporter importer;
  final SourcePathResolver sourcePaths;

  static const id = 'final_fantasy_xiv';
  static const sourceName = 'Final Fantasy XIV';
  static const albumName = 'FINAL FANTASY XIV Online';
  static const steamAppId = '39210';
  static const platform = 'PC';

  static const _extensions = {'.png', '.jpg', '.jpeg'};

  @override
  String get name => sourceName;

  @override
  String get folderGrantId => FolderGrantIds.finalFantasyXiv;

  @override
  bool isEnabled(AppSettings settings) => settings.finalFantasyXiv.enabled;

  @override
  SourceFolderRequirement? folderRequirement(AppSettings settings) {
    final config = settings.finalFantasyXiv;
    if (config.useCustomPath) {
      final path = config.sourcePath.trim();
      return path.isEmpty
          ? null
          : SourceFolderRequirement(
              id: folderGrantId,
              path: expandUserPath(path),
              automatic: false,
            );
    }

    final paths = automaticPaths(
      sourcePaths.finalFantasyXivScreenshots(),
      config.sourcePath,
    );
    if (paths.isEmpty) {
      return null;
    }
    return SourceFolderRequirement(
      id: folderGrantId,
      path: paths.firstWhere(
        (path) => Directory(path).existsSync(),
        orElse: () => paths.first,
      ),
      automatic: true,
    );
  }

  @override
  AppSettings withFolderPath(AppSettings settings, String path) {
    return settings.copyWith(
      finalFantasyXiv: settings.finalFantasyXiv.copyWith(
        useCustomPath: true,
        sourcePath: path,
      ),
    );
  }

  @override
  Future<ImportResult> collect(
    AppSettings settings, {
    ProgressCallback? onProgress,
  }) async {
    final config = settings.finalFantasyXiv;
    if (!config.enabled) {
      return ImportResult.empty(name);
    }
    final outputPath = settings.outputPath.trim();
    if (outputPath.isEmpty) {
      throw const FileSystemException('Select a library folder first.');
    }

    final requirement = folderRequirement(settings);
    final paths = config.useCustomPath
        ? [?requirement?.path]
        : automaticPaths(
            sourcePaths.finalFantasyXivScreenshots(),
            config.sourcePath,
          );
    // Two candidates can be one folder behind a symbolic link.
    final folders = <String, Directory>{};
    for (final path in paths) {
      final folder = Directory(path);
      if (await folder.exists()) {
        folders[await folder.resolveSymbolicLinks()] = folder;
      }
    }

    if (folders.isEmpty) {
      if (!config.useCustomPath) {
        return const ImportResult.warning(
          sourceName,
          '$sourceName was skipped because no screenshot folder was found.',
        );
      }
      if (requirement == null) {
        throw const FileSystemException(
          'Choose a $sourceName screenshot folder in Settings.',
        );
      }
      throw FileSystemException(
        'The selected $sourceName screenshot folder does not exist.',
        requirement.path,
      );
    }

    onProgress?.call(
      const SourceProgress(message: 'Scanning $sourceName screenshots…'),
    );
    final files = <File>[];
    for (final folder in folders.values) {
      files.addAll(
        await folder
            .list(followLinks: false)
            .where(
              (entity) =>
                  entity is File &&
                  _extensions.contains(p.extension(entity.path).toLowerCase()),
            )
            .cast<File>()
            .toList(),
      );
    }
    files.sort((left, right) => left.path.compareTo(right.path));

    final destination = Directory(
      p.join(expandUserPath(outputPath), platform, _albumName(settings)),
    );
    var imported = 0;
    var skipped = 0;
    for (var index = 0; index < files.length; index++) {
      onProgress?.call(
        SourceProgress(
          message: 'Importing $sourceName screenshots…',
          completed: index,
          total: files.length,
        ),
      );
      final file = files[index];
      final capturedAt = capturedAtFromName(p.basename(file.path));
      final copied = capturedAt == null
          ? await importer.copyByModifiedDate(file, destination)
          : await importer.copyAtDate(file, destination, capturedAt);
      if (copied) {
        imported++;
      } else {
        skipped++;
      }
    }

    onProgress?.call(
      SourceProgress(
        message: 'Processed $sourceName screenshots.',
        completed: files.length,
        total: files.length,
      ),
    );
    return ImportResult(source: name, imported: imported, skipped: skipped);
  }

  /// The Steam source puts its captures of this game in the same album, so a
  /// custom name set there applies here too.
  String _albumName(AppSettings settings) {
    final custom = settings.steam.customGames[steamAppId]?.trim();
    return custom == null || custom.isEmpty ? albumName : safeAlbumName(custom);
  }
}
