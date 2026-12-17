import '../presentation/call_controller.dart';

String? failureText(CallFailure failure) => switch (failure) {
  CallFailure.none => null,
  CallFailure.permission => 'Mikrofon veya kamera izni verilmedi.',
  CallFailure.quota => 'Bu ay için görüşme kotası doldu.',
  CallFailure.invalidRoom => 'Oda bulunamadı veya süresi doldu.',
  CallFailure.network => 'Bağlantı kurulamadı. Tekrar dene.',
  CallFailure.unavailable => 'Ses ve görüntü bağlantısı açılamadı.',
};
