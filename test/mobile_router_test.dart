import 'package:flutter_test/flutter_test.dart';
import 'package:skypilot_ai_mobile/services/mobile_action_router.dart';

void main() {
  group('MobileActionRouter.tryFastPath', () {
    test('routes open app commands natively', () {
      final d = MobileActionRouter.tryFastPath('open whatsapp');
      expect(d?.mode, 'device_action');
      expect(d?.action, 'open_app');
      expect(d?.args['name'], 'whatsapp');

      final wifi = MobileActionRouter.tryFastPath('open wifi settings');
      expect(wifi?.action, 'system_panel');
      expect(wifi?.args['panel'], 'wifi');
    });

    test('routes alarm, timer, flashlight, volume, battery and maps', () {
      final alarm = MobileActionRouter.tryFastPath('set alarm for 7:30 am');
      expect(alarm?.action, 'set_alarm');
      expect(alarm?.args['hour'], 7);
      expect(alarm?.args['minute'], 30);

      final alarmPm = MobileActionRouter.tryFastPath('set alarm at 6 pm');
      expect(alarmPm?.args['hour'], 18);

      final timer = MobileActionRouter.tryFastPath('set timer for 5 minutes');
      expect(timer?.action, 'set_timer');
      expect(timer?.args['seconds'], 300);

      expect(MobileActionRouter.tryFastPath('flashlight on')?.args['enabled'], isTrue);
      expect(MobileActionRouter.tryFastPath('flashlight off')?.args['enabled'], isFalse);
      expect(MobileActionRouter.tryFastPath('volume up')?.args['action'], 'up');
      expect(MobileActionRouter.tryFastPath('battery')?.action, 'battery');
      expect(MobileActionRouter.tryFastPath('navigate to Chennai Central')?.action, 'open_maps');
    });

    test('routes Level 2 accessibility actions cleanly', () {
      expect(MobileActionRouter.tryFastPath('go home')?.args['action'], 'home');
      expect(MobileActionRouter.tryFastPath('press back')?.args['action'], 'back');
      expect(MobileActionRouter.tryFastPath('scroll down')?.args['direction'], 'down');
      expect(MobileActionRouter.tryFastPath('read screen')?.action, 'screen_read');
      expect(MobileActionRouter.tryFastPath('tap Search')?.args['text'], 'Search');
      expect(MobileActionRouter.tryFastPath('type hello world')?.args['text'], 'hello world');
    });

    test('replies instantly to simple English greeting', () {
      final hi = MobileActionRouter.tryFastPath('hi');
      expect(hi?.mode, 'reply');
      expect(hi?.reply.toLowerCase().contains('skypilot'), isTrue);
    });
  });
}
