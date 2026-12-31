import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gaming_memories/services/source_paths.dart';
import 'package:path/path.dart' as p;

void main() {
  test('Steam discovery can use the real home outside a macOS sandbox', () {
    const resolver = SourcePathResolver(userHomeDirectory: '/Users/alice');

    expect(resolver.steamUserdataCandidates(), [
      p.join(
        '/Users/alice',
        'Library',
        'Application Support',
        'Steam',
        'userdata',
      ),
    ]);
  }, skip: !Platform.isMacOS);

  test('macOS discovery does not fall back to a sandbox container home', () {
    const resolver = SourcePathResolver(allowEnvironmentHome: false);

    expect(resolver.steamUserdataCandidates(), isEmpty);
    expect(resolver.hytaleScreenshots(), isNull);
    expect(resolver.minecraftScreenshots(), isEmpty);
  }, skip: !Platform.isMacOS);

  test('Hytale discovery uses the real macOS account home', () {
    const resolver = SourcePathResolver(userHomeDirectory: '/Users/alice');

    expect(
      resolver.hytaleScreenshots(),
      p.join('/Users/alice', 'Pictures', 'Hytale Screenshots'),
    );
  }, skip: !Platform.isMacOS);

  test('Final Fantasy XIV follows Steam libraries on other drives', () {
    final home = Directory.systemTemp.createTempSync('gaming-memories-home-');
    addTearDown(() => home.deleteSync(recursive: true));
    final steamapps = Directory(
      p.join(home.path, '.local', 'share', 'Steam', 'steamapps'),
    )..createSync(recursive: true);
    File(p.join(steamapps.path, 'libraryfolders.vdf')).writeAsStringSync('''
"libraryfolders"
{
  "0" { "path"  "${p.join(home.path, '.local', 'share', 'Steam')}" }
  "1" { "path"  "/mnt/games/SteamLibrary" }
}
''');

    final paths = SourcePaths.finalFantasyXivScreenshots(
      operatingSystem: 'linux',
      userHomeDirectory: home.path,
    );

    String prefix(String library, String appId) => p.join(
      library,
      'steamapps',
      'compatdata',
      appId,
      'pfx',
      'drive_c',
      'users',
      'steamuser',
      'Documents',
      'My Games',
      'FINAL FANTASY XIV - A Realm Reborn',
      'screenshots',
    );
    expect(paths.first, prefix(p.dirname(steamapps.path), '39210'));
    expect(paths, contains(prefix('/mnt/games/SteamLibrary', '39210')));
    expect(paths, contains(prefix('/mnt/games/SteamLibrary', '312060')));
    expect(
      paths,
      contains(p.join(home.path, '.xlcore', 'ffxivConfig', 'screenshots')),
    );
    expect(paths.toSet(), hasLength(paths.length));
  }, testOn: '!windows');

  test('Final Fantasy XIV checks Documents and OneDrive on Windows', () {
    String screenshots(String documents) => p.join(
      documents,
      'My Games',
      'FINAL FANTASY XIV - A Realm Reborn',
      'screenshots',
    );

    expect(
      SourcePaths.finalFantasyXivScreenshots(
        operatingSystem: 'windows',
        userHomeDirectory: '/users/alice',
        oneDriveDirectory: '/users/alice/OneDrive',
      ),
      [
        screenshots(p.join('/users/alice', 'Documents')),
        screenshots(p.join('/users/alice/OneDrive', 'Documents')),
      ],
    );
  });

  test('Final Fantasy XIV checks the macOS client and XIV on Mac', () {
    final paths = SourcePaths.finalFantasyXivScreenshots(
      operatingSystem: 'macos',
      userHomeDirectory: '/Users/alice',
    );

    expect(paths, hasLength(3));
    expect(
      paths.last,
      p.join(
        '/Users/alice',
        'Library',
        'Application Support',
        'XIV on Mac',
        'ffxivConfig',
        'screenshots',
      ),
    );
  });

  test('Minecraft discovery includes launcher and Flatpak Linux folders', () {
    expect(
      SourcePaths.minecraftScreenshots(
        operatingSystem: 'linux',
        userHomeDirectory: '/home/alice',
      ),
      [
        p.join('/home/alice', '.minecraft', 'screenshots'),
        p.join(
          '/home/alice',
          '.var',
          'app',
          'com.mojang.Minecraft',
          '.minecraft',
          'screenshots',
        ),
        p.join(
          '/home/alice',
          '.var',
          'app',
          'com.mojang.Minecraft',
          'data',
          'minecraft',
          'screenshots',
        ),
      ],
    );
  });

  test('Minecraft discovery uses the real macOS account home', () {
    expect(
      SourcePaths.minecraftScreenshots(
        operatingSystem: 'macos',
        userHomeDirectory: '/Users/alice',
      ),
      [
        p.join(
          '/Users/alice',
          'Library',
          'Application Support',
          'minecraft',
          'screenshots',
        ),
      ],
    );
  });

  test('Minecraft discovery uses the Windows roaming data folder', () {
    const appData = r'C:\Users\alice\AppData\Roaming';

    expect(
      SourcePaths.minecraftScreenshots(
        operatingSystem: 'windows',
        windowsAppDataDirectory: appData,
      ),
      [p.join(appData, '.minecraft', 'screenshots')],
    );
  });
}
