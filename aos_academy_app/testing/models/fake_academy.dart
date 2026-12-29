// AOS26: pretend academies for tests, with the facts the fake server needs.

import 'package:aos_academy_app/domain/models/academy.dart';
import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:aos_academy_app/domain/models/home_today.dart';

class FakeAcademy {
  FakeAcademy({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.standing = 'active',
    this.paidYet = true,
    this.pausedReason,
    this.ownerName = 'Owner',
    this.phone = '9876500000',
    this.whatsapp,
    this.address,
    this.studentsUsed = 12,
    this.studentLimit = 50,
    this.creditsLeft = 165,
    this.creditsTotal = 200,
    this.planWarning,
  });

  final String ownerName;
  final String phone;
  final String? whatsapp;
  final String? address;

  // Home (#6)
  int studentsUsed;
  int studentLimit;
  int creditsLeft;
  int creditsTotal;
  DateTime planEndsAt = DateTime.utc(2027, 1, 31);
  String? planWarning;

  // Plan and payments (#22)
  int packageId = 1;
  String packageName = 'Standard';
  int creditsHeld = 0;

  // Renew (#23): the package's price and credits a month.
  int pricePerMonthPaise = 100000;
  int creditsPerMonth = 200;

  // Home header logo (A-01): a data URL, as the website saves it.
  String? logoUrl;

  // Home activity (#7)
  HomeActivity activity = const HomeActivity();

  // What needs a look today (AD-35)
  HomeToday today = const HomeToday();

  final int id;
  final String name;
  final String email;
  String password;
  String standing;
  bool paidYet;
  String? pausedReason;
  int wrongTries = 0;
  bool locked = false;

  Academy toAcademy() => Academy(
        id: id,
        name: name,
        email: email,
        standing: standing,
        standingWords: standing == 'expired' ? 'Expired' : 'Active',
        planEndsAt: planEndsAt,
      );
}

/// Two academies, so tests can check one can't see the other's data.
List<FakeAcademy> defaultFakeAcademies() => [
      FakeAcademy(
        id: 1,
        name: 'Sri Abacus',
        email: 'sri@abacus.test',
        password: 'right password',
        ownerName: 'Lakshmi R',
        phone: '9876501234',
        address: '12 Gandhi Road, Madurai',
      ),
      FakeAcademy(
        id: 2,
        name: 'Star Abacus',
        email: 'star@abacus.test',
        password: 'star password',
        ownerName: 'Ravi K',
        phone: '9876505678',
      ),
    ];
