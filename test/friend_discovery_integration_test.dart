import 'package:flutter_test/flutter_test.dart';
import 'package:hazirol_mobile/data/api/api_social_repository.dart';
import 'package:hazirol_mobile/features/profile/phone_hash.dart';
import 'package:hazirol_mobile/features/profile/profile_invite.dart';

void main() {
  group('phone_hash', () {
    test('normalizes local Azerbaijani and international numbers to E.164', () {
      expect(normalizePhoneE164('050 123 45 67'), '+994501234567');
      expect(normalizePhoneE164('501234567'), '+994501234567');
      expect(normalizePhoneE164('00994501234567'), '+994501234567');
      expect(normalizePhoneE164('+994 (50) 123-45-67'), '+994501234567');
      expect(normalizePhoneE164('994501234567'), '+994501234567');
      expect(normalizePhoneE164('+1 415 555 0199'), '+14155550199');
      expect(normalizePhoneE164('1234'), isNull);
      expect(normalizePhoneE164(''), isNull);
    });

    test('computes deterministic lowercase 64-char SHA-256 hex digest', () {
      final hash = phoneClientSha256('+994501234567');
      expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(hash, phoneClientSha256('+994501234567'));
      expect(hash, isNot(phoneClientSha256('+994501234568')));
    });
  });

  group('parseProfileDeepLink', () {
    test('parses /u/<username> and /?user=<uuid>', () {
      expect(
        parseProfileDeepLink('https://hazirol.az/u/murad_99'),
        (username: 'murad_99', userId: null),
      );
      expect(
        parseProfileDeepLink('https://hazirol.az/u/@murad.99'),
        (username: 'murad.99', userId: null),
      );
      expect(
        parseProfileDeepLink('/u/aysel_k'),
        (username: 'aysel_k', userId: null),
      );
      const id = '123e4567-e89b-12d3-a456-426614174000';
      expect(
        parseProfileDeepLink('https://hazirol.az/?user=$id'),
        (username: null, userId: id),
      );
    });

    test('rejects invalid hosts and paths', () {
      expect(parseProfileDeepLink('https://evil.example/u/murad'), isNull);
      expect(parseProfileDeepLink('https://hazirol.az/i/ABC123'), isNull);
      expect(parseProfileDeepLink('https://hazirol.az/u/a'), isNull);
      expect(parseProfileDeepLink(null), isNull);
    });
  });

  group('social models', () {
    test('parses mutualFriendsCount, SocialConfig, ContactMatch, PhoneStatus', () {
      final person = SocialPerson.fromJson({
        'userId': 'u1',
        'displayName': 'Murad Əliyev',
        'username': 'murad',
        'mutualFriendsCount': 3,
      });
      expect(person.mutualFriendsCount, 3);
      expect(person.copyWith(isFollowing: true).mutualFriendsCount, 3);

      final profile = PublicUserProfile.fromJson({
        'userId': 'u1',
        'displayName': 'Murad Əliyev',
        'mutualFriendsCount': 4,
      });
      expect(profile.mutualFriendsCount, 4);

      final config = SocialConfig.fromJson({
        'publicProfileEnabled': true,
        'weeklyComparisonChartEnabled': false,
        'publicProfileQrEnabled': true,
        'contactDiscoveryEnabled': false,
      });
      expect(config.contactDiscoveryEnabled, isFalse);
      expect(config.weeklyComparisonChartEnabled, isFalse);

      final hash = phoneClientSha256('+994501234567');
      final match = ContactMatch.fromJson({
        'phoneHash': hash.toUpperCase(),
        'person': {
          'userId': 'u2',
          'displayName': 'Leyla',
          'mutualFriendsCount': 2,
        },
      });
      expect(match.phoneHash, hash);
      expect(match.person.mutualFriendsCount, 2);

      final status = PhoneStatus.fromJson({
        'verified': true,
        'maskedLast4': '•••• 4567',
        'contactDiscoverable': true,
      });
      expect(status.verified, isTrue);
      expect(status.maskedLast4, '•••• 4567');
      expect(status.contactDiscoverable, isTrue);
    });
  });
}
