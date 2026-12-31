import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'library_scanner.dart';

class SourcePathResolver {
  const SourcePathResolver({
    this.userHomeDirectory,
    this.allowEnvironmentHome = true,
  });

  final String? userHomeDirectory;
  final bool allowEnvironmentHome;

  List<String> steamUserdataCandidates() {
    return SourcePaths.steamUserdataCandidates(
      userHomeDirectory: userHomeDirectory,
      allowEnvironmentHome: allowEnvironmentHome,
    );
  }

  String? hytaleScreenshots() {
    return SourcePaths.hytaleScreenshots(
      userHomeDirectory: userHomeDirectory,
      allowEnvironmentHome: allowEnvironmentHome,
    );
  }

  List<String> finalFantasyXivScreenshots() {
    return SourcePaths.finalFantasyXivScreenshots(
      userHomeDirectory: userHomeDirectory,
      allowEnvironmentHome: allowEnvironmentHome,
    );
  }

  List<String> minecraftScreenshots() {
    return SourcePaths.minecraftScreenshots(
      userHomeDirectory: userHomeDirectory,
      allowEnvironmentHome: allowEnvironmentHome,
    );
  }
}

const _folderAccessChannel = MethodChannel('gaming-memories/folder-access');

Future<String?> platformUserHomeDirectory() async {
  if (!Platform.isMacOS) {
    return homeDirectory();
  }

  try {
    final path = await _folderAccessChannel.invokeMethod<String>(
      'userHomeDirectory',
    );
    return path?.trim().isEmpty == false ? path : null;
  } on PlatformException {
    return null;
  }
}

/// The folders a source reads while it discovers them itself.
///
/// The settings keep one path for both modes. A folder grant stores the
/// candidate it was given, which narrows discovery to that one. Any other stored
/// path is what a custom folder left behind, and does not count.
List<String> automaticPaths(List<String> candidates, String storedPath) {
  final stored = storedPath.trim();
  if (stored.isEmpty) {
    return candidates;
  }
  for (final candidate in candidates) {
    if (p.equals(candidate, expandUserPath(stored))) {
      return [candidate];
    }
  }
  return candidates;
}

abstract final class SourcePaths {
  static String? guildWars2Screenshots() {
    if (!Platform.isWindows) {
      return null;
    }
    final home = homeDirectory();
    return home == null
        ? null
        : p.join(home, 'Documents', 'Guild Wars 2', 'Screens');
  }

  static String? hytaleScreenshots({
    String? userHomeDirectory,
    bool allowEnvironmentHome = true,
  }) {
    if (!Platform.isMacOS && !Platform.isLinux) {
      return null;
    }
    final home =
        userHomeDirectory ?? (allowEnvironmentHome ? homeDirectory() : null);
    return home == null ? null : p.join(home, 'Pictures', 'Hytale Screenshots');
  }

  /// Every place an installation can write its screenshots, most common first.
  static List<String> finalFantasyXivScreenshots({
    String? userHomeDirectory,
    bool allowEnvironmentHome = true,
    String? operatingSystem,
    String? oneDriveDirectory,
  }) {
    final platform = operatingSystem ?? Platform.operatingSystem;
    final home =
        userHomeDirectory ?? (allowEnvironmentHome ? homeDirectory() : null);
    if (home == null) {
      return const [];
    }
    const game = 'FINAL FANTASY XIV - A Realm Reborn';
    String inDocuments(String documents) =>
        p.join(documents, 'My Games', game, 'screenshots');

    if (platform == 'windows') {
      final oneDrive =
          oneDriveDirectory ??
          (allowEnvironmentHome ? Platform.environment['OneDrive'] : null);
      return [
        inDocuments(p.join(home, 'Documents')),
        if (oneDrive != null && oneDrive.isNotEmpty)
          inDocuments(p.join(oneDrive, 'Documents')),
      ];
    }
    if (platform == 'macos') {
      final support = p.join(home, 'Library', 'Application Support');
      final bottleUser = p.join(
        support,
        'FINAL FANTASY XIV ONLINE',
        'Bottles',
        'published_Final_Fantasy',
        'drive_c',
        'users',
        'crossover',
      );
      return [
        inDocuments(p.join(home, 'Documents')),
        inDocuments(p.join(bottleUser, 'My Documents')),
        p.join(support, 'XIV on Mac', 'ffxivConfig', 'screenshots'),
      ];
    }
    if (platform == 'linux') {
      return [
        // The full game and the free trial have separate Proton prefixes.
        for (final library in _linuxSteamLibraries(home))
          for (final appId in const ['39210', '312060'])
            inDocuments(
              p.join(
                library,
                'steamapps',
                'compatdata',
                appId,
                'pfx',
                'drive_c',
                'users',
                'steamuser',
                'Documents',
              ),
            ),
        p.join(home, '.xlcore', 'ffxivConfig', 'screenshots'),
        p.join(
          home,
          '.var',
          'app',
          'dev.goats.xivlauncher',
          '.xlcore',
          'ffxivConfig',
          'screenshots',
        ),
      ];
    }
    return const [];
  }

  /// The Steam installations under [home], followed by the libraries they keep
  /// on other drives. Proton puts a game's prefix in the game's library.
  static List<String> _linuxSteamLibraries(String home) {
    final roots = [
      p.join(home, '.local', 'share', 'Steam'),
      p.join(home, '.steam', 'steam'),
      p.join(
        home,
        '.var',
        'app',
        'com.valvesoftware.Steam',
        '.local',
        'share',
        'Steam',
      ),
    ];
    final libraries = {...roots};
    final libraryPath = RegExp(r'"path"\s+"((?:[^"\\]|\\.)*)"');
    for (final root in roots) {
      try {
        final index = File(p.join(root, 'steamapps', 'libraryfolders.vdf'));
        if (!index.existsSync()) {
          continue;
        }
        for (final match in libraryPath.allMatches(index.readAsStringSync())) {
          libraries.add(match.group(1)!.replaceAll(r'\\', r'\'));
        }
      } on FileSystemException {
        continue;
      }
    }
    return libraries.toList(growable: false);
  }

  static List<String> minecraftScreenshots({
    String? userHomeDirectory,
    bool allowEnvironmentHome = true,
    String? operatingSystem,
    String? windowsAppDataDirectory,
  }) {
    final platform = operatingSystem ?? Platform.operatingSystem;
    if (platform == 'windows') {
      final appData =
          windowsAppDataDirectory ??
          (allowEnvironmentHome ? Platform.environment['APPDATA'] : null);
      return appData == null
          ? const []
          : [p.join(appData, '.minecraft', 'screenshots')];
    }

    final home =
        userHomeDirectory ?? (allowEnvironmentHome ? homeDirectory() : null);
    if (home == null) {
      return const [];
    }
    if (platform == 'macos') {
      return [
        p.join(
          home,
          'Library',
          'Application Support',
          'minecraft',
          'screenshots',
        ),
      ];
    }
    if (platform == 'linux') {
      return [
        p.join(home, '.minecraft', 'screenshots'),
        p.join(
          home,
          '.var',
          'app',
          'com.mojang.Minecraft',
          '.minecraft',
          'screenshots',
        ),
        p.join(
          home,
          '.var',
          'app',
          'com.mojang.Minecraft',
          'data',
          'minecraft',
          'screenshots',
        ),
      ];
    }
    return const [];
  }

  static List<String> steamUserdataCandidates({
    String? userHomeDirectory,
    bool allowEnvironmentHome = true,
  }) {
    if (Platform.isWindows) {
      return const [r'C:\Program Files (x86)\Steam\userdata'];
    }
    final home =
        userHomeDirectory ?? (allowEnvironmentHome ? homeDirectory() : null);
    if (home == null) {
      return const [];
    }
    if (Platform.isMacOS) {
      return [
        p.join(home, 'Library', 'Application Support', 'Steam', 'userdata'),
      ];
    }
    if (Platform.isLinux) {
      return [p.join(home, '.local', 'share', 'Steam', 'userdata')];
    }
    return const [];
  }
}
