import 'package:flutter_test/flutter_test.dart';
import 'package:tamyr/data/alert_service.dart';
import 'package:tamyr/data/automation_service.dart';
import 'package:tamyr/data/data.dart';

// The week 5 defense steps, checked on the demo database.
void main() {
  const uid = 'teacher-12', bed = 'school12-bed2';
  late AutomationService automation;
  late AlertService alerts;

  setUpAll(() {
    initServices();
    automation = AutomationService(uid)..start();
    alerts = AlertService(uid)..start();
  });
  tearDownAll(() {
    automation.dispose();
    alerts.dispose();
    demoBackend?.dispose();
  });

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 1500));
  Future<bool> isOn(String device) async =>
      (await greenhouseRepository.watchDevices(bed).first).firstWhere((d) => d.id == device).isOn;

  test('M4: dry soil does nothing in Manual and starts watering in Auto', () async {
    await wait();
    demoBackend!.demoDrySoil(bed);
    await wait();
    expect(await isOn('irrigation'), isFalse);
    await greenhouseRepository.setMode(bed, 'auto');
    await wait();
    expect(await isOn('irrigation'), isTrue);
  });

  test('M5: 45 °C creates an alert, and Auto opens the window', () async {
    demoBackend!.demoHeatWave(bed);
    await wait();
    final list = await greenhouseRepository.watchAlerts(uid).first;
    expect(list.any((a) => a.greenhouseId == bed && a.param == 'airTemp' && a.value == 45 && !a.read), isTrue);
    expect(await isOn('window'), isTrue);
  });

  test('M7: automation uses a new threshold, −50 % is rejected', () async {
    const other = 'school12-bed3';
    final g = (await greenhouseRepository.watchGreenhouse(other).first)!;
    await greenhouseRepository.setMode(other, 'auto');
    await wait();
    Future<bool> watering() async =>
        (await greenhouseRepository.watchDevices(other).first).firstWhere((d) => d.id == 'irrigation').isOn;
    expect(await watering(), isFalse);
    await greenhouseRepository.updateSettings(other, g.settings.copyWith(soilMin: 95));
    await wait();
    expect(await watering(), isTrue);
    expect(g.settings.copyWith(soilMin: -50).validate(), isNotNull);
  });
}
