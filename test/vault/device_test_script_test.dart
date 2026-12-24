// scripts/device_test.sh must not go on without a real iPhone: `flutter run`
// would pick Chrome. A stub `flutter` lists the devices and logs its arguments.
// It runs a copy: in the repo a personal assets/seed/seed.json stops the script.
@TestOn('mac-os')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('device_test_script'));
  tearDown(() => tmp.deleteSync(recursive: true));

  String device(String id, String name, String platform, {bool sim = false}) =>
      '{"id":"$id","name":"$name","targetPlatform":"$platform","emulator":$sim}';
  final chrome = device('chrome', 'Chrome', 'web-javascript');
  final simulator = device('SIM', 'iPhone 17', 'ios', sim: true);
  final mine = device('ID-1', 'My iPhone', 'ios');
  final other = device('ID-2', 'Other iPhone', 'ios');

  /// Runs the script; the stub's `flutter run` fails, so it always stops there.
  (int, String, String) run(List<String> devices, [List<String> args = const []]) {
    final log = File('${tmp.path}/log')..writeAsStringSync('');
    final stub = File('${tmp.path}/flutter')
      ..writeAsStringSync('''
#!/bin/bash
echo "\$*" >>'${log.path}'
case "\$1" in
  devices) echo '[${devices.join(',')}]' ;;
  run) exit 1 ;;
esac
''');
    Process.runSync('chmod', ['+x', stub.path]);
    Directory('${tmp.path}/repo/scripts').createSync(recursive: true);
    final script = File('scripts/device_test.sh')
        .copySync('${tmp.path}/repo/scripts/device_test.sh');
    final r = Process.runSync(
      script.path,
      args,
      environment: {'PATH': '${tmp.path}:/usr/bin:/bin'},
    );
    return (r.exitCode, '${r.stderr}', log.readAsStringSync());
  }

  test('stops before building when no real iPhone is connected', () {
    final (code, err, log) = run([chrome, simulator]);
    expect(code, 1);
    expect(err, contains('No iPhone found'));
    expect(log, 'devices --machine\n');
  });

  test('stops when the named iPhone is not there', () {
    final (code, err, log) = run([mine], ['Chrome']);
    expect(code, 1);
    expect(err, contains('No iPhone called "Chrome" found'));
    expect(log, isNot(contains('run ')));
  });

  test('asks which one when several are connected', () {
    final (code, err, log) = run([mine, other]);
    expect(code, 1);
    expect(err, allOf(contains('More than one'), contains('ID-1'), contains('ID-2')));
    expect(log, isNot(contains('run ')));
  });

  test('installs on the id of the connected or named iPhone', () {
    expect(run([chrome, mine]).$3, contains('run --release --no-resident -d ID-1\n'));
    expect(run([mine, other], ['other']).$3, contains('-d ID-2\n'));
  });
}
