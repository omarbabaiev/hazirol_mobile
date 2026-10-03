import 'package:hazirol_mobile/data/models/json_read.dart';

/// `FaqView`.
class FaqItem {
  final String id;
  final String category;
  final String question;
  final String answer;
  final int ordinal;

  const FaqItem({
    required this.id,
    required this.category,
    required this.question,
    required this.answer,
    required this.ordinal,
  });

  factory FaqItem.fromJson(Map<String, dynamic> json) => FaqItem(
        id: jStr(json['id']) ?? '',
        category: jStr(json['category']) ?? 'GENERAL',
        question: jStr(json['question']) ?? '',
        answer: jStr(json['answer']) ?? '',
        ordinal: jInt(json['ordinal']),
      );
}

/// `LegalPageView` (TERMS | PRIVACY).
class LegalPage {
  final String type;
  final int revision;
  final String title;
  final String content;
  final DateTime? publishedAt;

  const LegalPage({
    required this.type,
    required this.revision,
    required this.title,
    required this.content,
    this.publishedAt,
  });

  factory LegalPage.fromJson(Map<String, dynamic> json) => LegalPage(
        type: jStr(json['type']) ?? '',
        revision: jInt(json['revision']),
        title: jStr(json['title']) ?? '',
        content: jStr(json['content']) ?? '',
        publishedAt: jDate(json['publishedAt']),
      );
}

/// `ContactMessageView`.
class SupportMessage {
  final String id;
  final String? subject;
  final String message;

  /// NEW | ANSWERED | CLOSED
  final String status;
  final DateTime? receivedAt;
  final String? answer;
  final DateTime? answeredAt;

  const SupportMessage({
    required this.id,
    this.subject,
    required this.message,
    required this.status,
    this.receivedAt,
    this.answer,
    this.answeredAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> json) => SupportMessage(
        id: jStr(json['id']) ?? '',
        subject: jStr(json['subject']),
        message: jStr(json['message']) ?? '',
        status: jStr(json['status']) ?? 'NEW',
        receivedAt: jDate(json['receivedAt']),
        answer: jStr(json['answer']),
        answeredAt: jDate(json['answeredAt']),
      );
}

/// `InboxItemView`.
class InboxNotification {
  final String id;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final DateTime? sentAt;

  const InboxNotification({
    required this.id,
    required this.title,
    required this.body,
    this.data = const {},
    this.sentAt,
  });

  factory InboxNotification.fromJson(Map<String, dynamic> json) =>
      InboxNotification(
        id: jStr(json['id']) ?? '',
        title: jStr(json['title']) ?? '',
        body: jStr(json['body']) ?? '',
        data: jMap(json['data']) ?? const {},
        sentAt: jDate(json['sentAt']),
      );
}

/// `PreferenceView`.
class NotificationPreferences {
  final bool streak;
  final bool study;
  final bool offers;

  const NotificationPreferences({
    this.streak = true,
    this.study = true,
    this.offers = true,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      NotificationPreferences(
        streak: jBool(json['streak'], true),
        study: jBool(json['study'], true),
        offers: jBool(json['offers'], true),
      );

  Map<String, dynamic> toJson() => {
        'streak': streak,
        'study': study,
        'offers': offers,
      };

  NotificationPreferences copyWith({bool? streak, bool? study, bool? offers}) =>
      NotificationPreferences(
        streak: streak ?? this.streak,
        study: study ?? this.study,
        offers: offers ?? this.offers,
      );

  bool get anyEnabled => streak || study || offers;
}

/// `DeviceView`.
class UserDevice {
  final String id;
  final String deviceId;
  final String? platform;
  final String? name;
  final DateTime? registeredAt;
  final DateTime? lastSeenAt;
  final bool current;

  const UserDevice({
    required this.id,
    required this.deviceId,
    this.platform,
    this.name,
    this.registeredAt,
    this.lastSeenAt,
    this.current = false,
  });

  factory UserDevice.fromJson(Map<String, dynamic> json) => UserDevice(
        id: jStr(json['id']) ?? '',
        deviceId: jStr(json['deviceId']) ?? '',
        platform: jStr(json['platform']),
        name: jStr(json['name']),
        registeredAt: jDate(json['registeredAt']),
        lastSeenAt: jDate(json['lastSeenAt']),
        current: jBool(json['current']),
      );
}

/// `DevicesView`.
class UserDevices {
  final int limit;
  final int removalsLeft;
  final List<UserDevice> devices;

  const UserDevices({
    this.limit = 0,
    this.removalsLeft = 0,
    this.devices = const [],
  });

  factory UserDevices.fromJson(Map<String, dynamic> json) => UserDevices(
        limit: jInt(json['limit']),
        removalsLeft: jInt(json['removalsLeft']),
        devices: jList(json['devices'], UserDevice.fromJson),
      );
}
