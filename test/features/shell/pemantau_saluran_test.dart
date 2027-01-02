import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/bersama/pembaru_live.dart';

void main() {
  test('data dibaca ulang hanya sesudah saluran tersambung lagi', () {
    final p = PemantauSaluran();
    const tersambung = RealtimeSubscribeStatus.subscribed;
    expect(p.tersambungLagi(tersambung), isFalse, reason: 'sambungan pertama');
    expect(p.tersambungLagi(RealtimeSubscribeStatus.channelError), isFalse);
    expect(p.tersambungLagi(RealtimeSubscribeStatus.timedOut), isFalse);
    expect(p.tersambungLagi(tersambung), isTrue);
    expect(p.tersambungLagi(tersambung), isFalse);
    expect(p.tersambungLagi(RealtimeSubscribeStatus.closed), isFalse);
    expect(p.tersambungLagi(tersambung), isTrue);
  });
}
