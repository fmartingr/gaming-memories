import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gaming_memories/models/app_settings.dart';
import 'package:gaming_memories/services/source_paths.dart';
import 'package:gaming_memories/sources/final_fantasy_xiv_source.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory source;
  late Directory output;

  setUp(() async {
    source = await Directory.systemTemp.createTemp('gaming-memories-ffxiv-');
    output = await Directory.systemTemp.createTemp('gaming-memories-output-');
  });

  tearDown(() async {
    await source.delete(recursive: true);
    await output.delete(recursive: true);
  });

  AppSettings settings({
    bool enabled = true,
    bool useCustomPath = true,
    String? sourcePath,
    Map<String, String> customGames = const {},
  }) {
    return AppSettings(
      outputPath: output.path,
      finalFantasyXiv: SourceSettings(
        enabled: enabled,
        useCustomPath: useCustomPath,
        sourcePath: sourcePath ?? source.path,
      ),
      steam: SteamSettings(
        enabled: false,
        useCustomPath: false,
        userdataPath: '',
        onlineGallery: false,
        userId: '',
        apiKey: '',
        downloadCovers: false,
        ignoredGames: const [],
        customGames: customGames,
      ),
    );
  }

  Future<File> write(Directory directory, String name) {
    return File(p.join(directory.path, name)).writeAsString(name);
  }

  String album([String name = 'FINAL FANTASY XIV Online']) =>
      p.join(output.path, 'PC', name);

  test('dates PNG and JPEG screenshots from their file names', () async {
    await write(source, 'ffxiv_29122026_110356_852.png');
    await write(source, 'ffxiv_03012027_000102_003.JPG');
    await write(source, 'notes.txt');
    final nested = Directory(p.join(source.path, 'nested'))..createSync();
    await write(nested, 'ffxiv_01012027_010101_001.png');

    final result = await const FinalFantasyXivSource().collect(settings());

    expect(result.imported, 2);
    expect(result.skipped, 0);
    final png = File(p.join(album(), '2026-12-29_11-03-56.png'));
    expect(png.existsSync(), isTrue);
    expect(png.lastModifiedSync(), DateTime(2026, 12, 29, 11, 3, 56));
    expect(
      File(p.join(album(), '2027-01-03_00-01-02.jpg')).existsSync(),
      isTrue,
    );
    expect(Directory(album()).listSync(), hasLength(2));
  });

  test('uses the file date when the name has none', () async {
    final file = await write(source, 'favourite.png');
    await file.setLastModified(DateTime(2026, 9, 1, 10, 11, 12));

    await const FinalFantasyXivSource().collect(settings());

    expect(
      File(p.join(album(), '2026-09-01_10-11-12.png')).existsSync(),
      isTrue,
    );
  });

  test('skips screenshots it already imported', () async {
    await write(source, 'ffxiv_29122026_110356_852.png');
    await const FinalFantasyXivSource().collect(settings());

    final result = await const FinalFantasyXivSource().collect(settings());

    expect(result.imported, 0);
    expect(result.skipped, 1);
  });

  test('keeps a dot-only custom name inside the platform folder', () async {
    await write(source, 'ffxiv_29122026_110356_852.png');

    await const FinalFantasyXivSource().collect(
      settings(customGames: {'39210': '..'}),
    );

    expect(Directory(album('Unknown Steam game')).listSync(), hasLength(1));
  });

  test('follows the custom Steam name for the shared album', () async {
    await write(source, 'ffxiv_29122026_110356_852.png');

    await const FinalFantasyXivSource().collect(
      settings(customGames: {'39210': 'FFXIV: Dawntrail'}),
    );

    expect(Directory(album('FFXIV_ Dawntrail')).listSync(), hasLength(1));
  });

  test('imports every automatic folder once', () async {
    final proton = Directory(p.join(source.path, 'proton'))..createSync();
    final launcher = Directory(p.join(source.path, 'launcher'))..createSync();
    final link = Link(p.join(source.path, 'link'))..createSync(proton.path);
    await write(proton, 'ffxiv_29122026_110356_852.png');
    await write(launcher, 'ffxiv_30122026_110356_852.png');

    final result = await FinalFantasyXivSource(
      sourcePaths: _TestPaths([proton.path, launcher.path, link.path]),
    ).collect(settings(useCustomPath: false, sourcePath: ''));

    expect(result.imported, 2);
    expect(result.skipped, 0);
  }, testOn: '!windows');

  test('ignores a leftover custom path in automatic mode', () async {
    final custom = Directory(p.join(source.path, 'custom'))..createSync();
    final automatic = Directory(p.join(source.path, 'automatic'))..createSync();
    await write(custom, 'ffxiv_29122026_110356_852.png');
    await write(automatic, 'ffxiv_30122026_110356_852.png');
    final finalFantasy = FinalFantasyXivSource(
      sourcePaths: _TestPaths([automatic.path]),
    );
    final value = settings(useCustomPath: false, sourcePath: custom.path);

    await finalFantasy.collect(value);

    expect(finalFantasy.folderRequirement(value)!.path, automatic.path);
    expect(Directory(album()).listSync().single.path, contains('2026-12-30'));
  });

  test('narrows automatic mode to a stored candidate', () {
    final first = Directory(p.join(source.path, 'first'))..createSync();
    final second = Directory(p.join(source.path, 'second'))..createSync();
    final finalFantasy = FinalFantasyXivSource(
      sourcePaths: _TestPaths([first.path, second.path]),
    );

    final requirement = finalFantasy.folderRequirement(
      settings(useCustomPath: false, sourcePath: second.path),
    );

    expect(requirement!.path, second.path);
    expect(requirement.automatic, isTrue);
  });

  test('requires the first automatic folder that exists', () {
    final present = Directory(p.join(source.path, 'present'))..createSync();
    final finalFantasy = FinalFantasyXivSource(
      sourcePaths: _TestPaths([p.join(source.path, 'missing'), present.path]),
    );

    final requirement = finalFantasy.folderRequirement(
      settings(useCustomPath: false, sourcePath: ''),
    );

    expect(requirement!.path, present.path);
  });

  test('warns when automatic discovery finds no folder', () async {
    final result = await FinalFantasyXivSource(
      sourcePaths: _TestPaths([p.join(source.path, 'missing')]),
    ).collect(settings(useCustomPath: false, sourcePath: ''));

    expect(result.imported, 0);
    expect(
      result.warning,
      'Final Fantasy XIV was skipped because no screenshot folder was found.',
    );
  });

  test('rejects a missing custom folder', () {
    expect(
      const FinalFantasyXivSource().collect(
        settings(sourcePath: p.join(source.path, 'missing')),
      ),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('does not inspect folders while disabled', () async {
    final result = await const FinalFantasyXivSource().collect(
      settings(enabled: false, sourcePath: p.join(source.path, 'missing')),
    );

    expect(result.imported, 0);
    expect(result.warning, isNull);
  });
}

class _TestPaths extends SourcePathResolver {
  const _TestPaths(this.paths);

  final List<String> paths;

  @override
  List<String> finalFantasyXivScreenshots() => paths;
}
