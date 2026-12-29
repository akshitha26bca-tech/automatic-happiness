import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_record_locker/app.dart';
import 'package:health_record_locker/models/health_category.dart';
import 'package:health_record_locker/navigation/app_destination.dart';
import 'package:health_record_locker/services/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ValueKey<String> _navDrawerButtonKey =
    ValueKey<String>('nav-drawer-button');
const ValueKey<String> _dashboardScreenKey =
    ValueKey<String>('dashboard-screen');
const ValueKey<String> _shellFabKey =
    ValueKey<String>('shell-add-record-fab');
const ValueKey<String> _saveRecordKey =
    ValueKey<String>('record-save-button');

Future<void> _seedSignedInUser() async {
  final authRepository = AuthRepository();
  await authRepository.register(
    fullName: 'Priya Sharma',
    email: 'priya@example.com',
    password: 'password123',
  );
}

Future<void> _pumpSignedInApp(WidgetTester tester) async {
  await tester.pumpWidget(const HealthRecordLockerApp());
  await tester.pumpAndSettle();
}

Future<void> _openDrawer(WidgetTester tester) async {
  final button = find.byKey(_navDrawerButtonKey);
  expect(button, findsOneWidget);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _chooseDrawerDestination(
  WidgetTester tester,
  AppDestination destination,
) async {
  await _openDrawer(tester);
  final item = find.byKey(destination.navKey);
  expect(item, findsOneWidget);
  await tester.ensureVisible(item);
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _openShortcutFromAllRecords(
  WidgetTester tester,
  String label,
) async {
  await _chooseDrawerDestination(tester, AppDestination.allRecords);
  final shortcut = find.text(label);
  expect(shortcut, findsOneWidget);
  await tester.ensureVisible(shortcut);
  await tester.pumpAndSettle();
  await tester.tap(shortcut);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('first launch shows Create Account and registers a local user',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HealthRecordLockerApp());
    await tester.pumpAndSettle();

    expect(find.text('Health Record Locker'), findsOneWidget);
    expect(find.text('Create Account'), findsWidgets);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Priya Sharma');
    await tester.enterText(fields.at(1), 'priya@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'password123');

    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
    expect(find.text('Welcome, Priya'), findsOneWidget);
    expect(find.text('Stored offline on this device'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });

  testWidgets(
      'shows the dashboard overview, quick actions, recent records, and categories',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
    expect(find.text('Health Record Locker'), findsOneWidget);
    expect(find.text('Welcome, Priya'), findsOneWidget);
    expect(find.text('Stored offline on this device'), findsOneWidget);

    expect(find.text('Health overview'), findsOneWidget);
    expect(find.text('Total records'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);

    const quickActionKeys = <String>[
      'dashboard-action-add-record',
      'dashboard-action-search',
      'dashboard-action-all-records',
      'dashboard-action-categories',
      'dashboard-action-profile',
      'dashboard-action-settings',
    ];
    for (final keyName in quickActionKeys) {
      expect(find.byKey(ValueKey<String>(keyName)), findsOneWidget);
    }

    expect(
      find.byKey(const ValueKey<String>('dashboard-recent-sample-cbc-2026')),
      findsOneWidget,
    );
    expect(find.text('Annual Complete Blood Count (CBC)'), findsOneWidget);
    expect(find.text('Document categories'), findsOneWidget);
    expect(
      find.text('Browse records grouped like local folders.'),
      findsOneWidget,
    );
    for (final category in HealthCategory.values) {
      expect(
        find.byKey(ValueKey<String>('dashboard-category-${category.id}')),
        findsOneWidget,
      );
    }
  });

  testWidgets(
      'compact drawer navigates to every destination and launches Add Record',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    expect(find.byKey(_navDrawerButtonKey), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('wide-navigation')), findsNothing);
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);

    await _openDrawer(tester);
    for (final destination in AppDestination.values) {
      expect(
        find.byKey(destination.navKey),
        findsOneWidget,
        reason: 'Expected ${destination.label} in the navigation drawer.',
      );
    }
    await tester.tap(find.byKey(AppDestination.allRecords.navKey));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('records-screen')), findsOneWidget);
    expect(find.text('All Records'), findsOneWidget);
    expect(find.byKey(_shellFabKey), findsOneWidget);

    await _chooseDrawerDestination(tester, AppDestination.categories);
    expect(
      find.byKey(const ValueKey<String>('categories-screen')),
      findsOneWidget,
    );
    expect(
      find.text('Browse medical documents grouped like local folders.'),
      findsOneWidget,
    );
    expect(find.byKey(_shellFabKey), findsOneWidget);

    await _chooseDrawerDestination(tester, AppDestination.search);
    expect(find.byKey(const ValueKey<String>('search-screen')), findsOneWidget);
    expect(
      find.text(
        'Find records by title, hospital, doctor, category, or date — results update instantly.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(_shellFabKey), findsOneWidget);

    await _chooseDrawerDestination(tester, AppDestination.profile);
    expect(
      find.byKey(const ValueKey<String>('profile-screen-list')),
      findsOneWidget,
    );
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.byKey(_shellFabKey), findsNothing);

    await _chooseDrawerDestination(tester, AppDestination.settings);
    final settingsScreen = find.byKey(const ValueKey<String>('settings-screen'));
    expect(settingsScreen, findsOneWidget);
    expect(
      find.descendant(of: settingsScreen, matching: find.text('Settings')),
      findsOneWidget,
    );
    expect(
      find.text('Account, local storage, appearance, and offline backup tools.'),
      findsOneWidget,
    );
    expect(find.byKey(_shellFabKey), findsNothing);

    await _chooseDrawerDestination(tester, AppDestination.dashboard);
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
    expect(find.text('Welcome, Priya'), findsOneWidget);

    await _chooseDrawerDestination(tester, AppDestination.addRecord);
    expect(find.text('Add Health Record'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('record-title-field')),
      findsOneWidget,
    );
    expect(find.byKey(_dashboardScreenKey), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
  });

  testWidgets('filters records from the All Records screen',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.allRecords);
    expect(find.byKey(const ValueKey<String>('records-screen')), findsOneWidget);
    expect(find.text('Stored offline on this device'), findsOneWidget);

    final searchField =
        find.byKey(const ValueKey<String>('records-search-field'));
    expect(searchField, findsOneWidget);
    await tester.ensureVisible(searchField);
    await tester.enterText(searchField, 'Chest X-Ray');
    await tester.pumpAndSettle();

    expect(find.text('Chest X-Ray (PA View)'), findsOneWidget);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsNothing);
    expect(find.text('Showing 1 of 5 records'), findsOneWidget);
  });

  testWidgets('All Records shows saved records and opens View Details',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.allRecords);
    final cbcCard =
        find.byKey(const ValueKey<String>('record-card-sample-cbc-2026'));
    expect(cbcCard, findsOneWidget);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsOneWidget);
    expect(find.text('Lab Report'), findsOneWidget);
    expect(find.textContaining('City Diagnostics Lab'), findsOneWidget);

    final viewDetails = find.descendant(
      of: cbcCard,
      matching: find.text('View Details'),
    );
    expect(viewDetails, findsOneWidget);
    await tester.ensureVisible(viewDetails);
    await tester.pumpAndSettle();
    await tester.tap(viewDetails);
    await tester.pumpAndSettle();

    expect(find.text('Record Details'), findsOneWidget);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsOneWidget);
    expect(find.text('City Diagnostics Lab'), findsOneWidget);
  });

  testWidgets('edits a record from All Records and saves changes',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.allRecords);
    final cbcCard =
        find.byKey(const ValueKey<String>('record-card-sample-cbc-2026'));
    final editButton = find.descendant(
      of: cbcCard,
      matching: find.byTooltip('Edit record'),
    );
    expect(editButton, findsOneWidget);
    await tester.ensureVisible(editButton);
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    expect(find.text('Edit Record'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('record-date-field')),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('record-title-field')),
      'Edited CBC Report',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-hospital-field')),
      'City General Hospital',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-doctor-field')),
      'Dr. Meera Nair',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-notes-field')),
      'Edited personal notes.',
    );

    final prescriptionType = find.byKey(
      const ValueKey<String>('record-type-prescription'),
    );
    await tester.ensureVisible(prescriptionType);
    await tester.tap(prescriptionType);
    await tester.pumpAndSettle();

    final saveButton = find.byKey(_saveRecordKey);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Health record updated.'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('records-screen')), findsOneWidget);
    expect(find.text('Edited CBC Report'), findsOneWidget);
    expect(find.text('City General Hospital'), findsOneWidget);
    expect(find.text('Edited personal notes.'), findsOneWidget);
    expect(find.text('Prescription'), findsWidgets);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsNothing);
  });

  testWidgets('deletes a record from All Records after confirmation',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.allRecords);
    final cbcCard =
        find.byKey(const ValueKey<String>('record-card-sample-cbc-2026'));
    expect(find.text('Annual Complete Blood Count (CBC)'), findsOneWidget);

    final deleteButton = find.descendant(
      of: cbcCard,
      matching: find.byTooltip('Delete record'),
    );
    expect(deleteButton, findsOneWidget);
    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Delete record?'), findsOneWidget);
    expect(
      find.textContaining('Remove "Annual Complete Blood Count (CBC)"'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete record?'), findsNothing);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsOneWidget);

    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Health record deleted.'), findsOneWidget);
    expect(cbcCard, findsNothing);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsNothing);
  });

  testWidgets('Add Record form shows all requested fields and validates input',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    final addAction =
        find.byKey(const ValueKey<String>('dashboard-action-add-record'));
    await tester.ensureVisible(addAction);
    await tester.tap(addAction);
    await tester.pumpAndSettle();

    expect(find.text('Add Health Record'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('record-title-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('record-hospital-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('record-doctor-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('record-date-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('record-notes-field')),
      findsOneWidget,
    );
    expect(find.byKey(_saveRecordKey), findsOneWidget);
    expect(find.text('Record title *'), findsOneWidget);
    expect(find.text('Document type *'), findsOneWidget);
    expect(find.text('Hospital name (optional)'), findsOneWidget);
    expect(find.text('Doctor name (optional)'), findsOneWidget);
    expect(find.text('Record date *'), findsOneWidget);
    expect(find.text('Personal notes (optional)'), findsOneWidget);
    expect(find.text('Save Record'), findsOneWidget);

    // At the 800px test width the hospital and doctor fields sit side by side.
    final hospitalTop = tester.getTopLeft(
      find.byKey(const ValueKey<String>('record-hospital-field')),
    );
    final doctorTop = tester.getTopLeft(
      find.byKey(const ValueKey<String>('record-doctor-field')),
    );
    expect(doctorTop.dy, equals(hospitalTop.dy));
    expect(doctorTop.dx, greaterThan(hospitalTop.dx));

    final saveButton = find.byKey(_saveRecordKey);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter a record title.'), findsOneWidget);
    expect(find.text('Add Health Record'), findsOneWidget);
    expect(find.text('Health record added to locker.'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey<String>('record-title-field')),
      'Valid Record Title',
    );
    final longHospital = List<String>.filled(101, 'H').join();
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-hospital-field')),
      longHospital,
    );
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Please enter a record title.'), findsNothing);
    expect(
      find.text('Hospital name must be 100 characters or fewer.'),
      findsOneWidget,
    );
    expect(find.text('Add Health Record'), findsOneWidget);
  });

  testWidgets('adds a health record with hospital, doctor, and notes',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    final addAction =
        find.byKey(const ValueKey<String>('dashboard-action-add-record'));
    await tester.ensureVisible(addAction);
    await tester.tap(addAction);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('record-title-field')),
      'Dental Checkup Summary',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-hospital-field')),
      'City Dental Clinic',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-doctor-field')),
      'Dr. Ananya Rao',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('record-notes-field')),
      'Routine dental checkup. No cavities found.',
    );

    final saveButton = find.byKey(_saveRecordKey);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Health record added to locker.'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('records-screen')), findsOneWidget);
    expect(find.text('Dental Checkup Summary'), findsOneWidget);
    expect(find.textContaining('Dr. Ananya Rao'), findsOneWidget);
    expect(find.text('City Dental Clinic'), findsOneWidget);
    expect(find.text('View Details'), findsWidgets);

    // Let the confirmation snack bar dismiss before opening the new record.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Health record added to locker.'), findsNothing);

    final recordsSearch =
        find.byKey(const ValueKey<String>('records-search-field'));
    await tester.ensureVisible(recordsSearch);
    await tester.enterText(recordsSearch, 'Dental');
    await tester.pumpAndSettle();

    expect(find.text('Showing 1 of 6 records'), findsOneWidget);
    expect(find.text('Dental Checkup Summary'), findsOneWidget);
    expect(find.text('Annual Complete Blood Count (CBC)'), findsNothing);

    final newRecordTitle = find.text('Dental Checkup Summary');
    await tester.ensureVisible(newRecordTitle);
    await tester.pumpAndSettle();
    await tester.tap(newRecordTitle);
    await tester.pumpAndSettle();

    expect(find.text('Record Details'), findsOneWidget);
    expect(find.text('Doctor'), findsOneWidget);
    expect(find.text('Dr. Ananya Rao'), findsOneWidget);
    expect(find.text('Hospital'), findsOneWidget);
    expect(find.text('City Dental Clinic'), findsOneWidget);
    expect(
      find.text('Routine dental checkup. No cavities found.'),
      findsOneWidget,
    );
  });

  testWidgets('Search destination filters records by title',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.search);
    expect(find.byKey(const ValueKey<String>('search-screen')), findsOneWidget);
    expect(
      find.text(
        'Find records by title, hospital, doctor, category, or date — results update instantly.',
      ),
      findsOneWidget,
    );

    final searchField =
        find.byKey(const ValueKey<String>('search-screen-field'));
    await tester.enterText(searchField, 'Chest X-Ray');
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('search-result-sample-xray-chest')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-cbc-2026')),
      findsNothing,
    );
    expect(find.text('Chest X-Ray (PA View)'), findsOneWidget);
    expect(find.text('Showing 1 of 5 records'), findsOneWidget);
  });

  testWidgets(
      'Search instantly filters by doctor/provider, category, date text, and date filter',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.search);
    final searchField =
        find.byKey(const ValueKey<String>('search-screen-field'));

    await tester.enterText(searchField, 'Meera Greenview');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-rx-allergy')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-cbc-2026')),
      findsNothing,
    );
    expect(find.text('Showing 1 of 5 records'), findsOneWidget);

    await tester.enterText(searchField, 'Imaging');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-xray-chest')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-rx-allergy')),
      findsNothing,
    );
    expect(find.text('Showing 1 of 5 records'), findsOneWidget);

    await tester.enterText(searchField, '${DateTime.now().year}');
    await tester.pumpAndSettle();
    expect(find.text('Showing 5 of 5 records'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-cbc-2026')),
      findsOneWidget,
    );

    final thisMonthChip = find.byKey(
      const ValueKey<String>('search-date-filter-thisMonth'),
    );
    await tester.ensureVisible(thisMonthChip);
    await tester.pumpAndSettle();
    await tester.tap(thisMonthChip);
    await tester.pumpAndSettle();

    expect(find.text('Showing 2 of 5 records'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-cbc-2026')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-xray-chest')),
      findsNothing,
    );

    final clearButton = find.text('Clear');
    await tester.ensureVisible(clearButton);
    await tester.pumpAndSettle();
    await tester.tap(clearButton);
    await tester.pumpAndSettle();

    expect(find.text('5 records in your locker'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('search-result-sample-cbc-2026')),
      findsOneWidget,
    );
  });

  testWidgets('opens Profile and updates the user profile',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.profile);
    expect(
      find.byKey(const ValueKey<String>('profile-screen-list')),
      findsOneWidget,
    );
    expect(find.text('My Profile'), findsOneWidget);

    final nameField =
        find.byKey(const ValueKey<String>('profile-name-field'));
    await tester.ensureVisible(nameField);
    await tester.enterText(nameField, 'Priya Nair');

    final bloodGroupChip = find.text('O+');
    await tester.ensureVisible(bloodGroupChip);
    await tester.pumpAndSettle();
    await tester.tap(bloodGroupChip);
    await tester.pumpAndSettle();

    final saveButton = find.widgetWithText(FilledButton, 'Save Profile');
    expect(saveButton, findsOneWidget);
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Profile updated successfully.'), findsOneWidget);
    expect(find.text('Blood O+'), findsOneWidget);
    expect(find.text('Priya Nair'), findsWidgets);
  });

  testWidgets('Settings opens Profile and signs out after confirmation',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _chooseDrawerDestination(tester, AppDestination.settings);
    final settingsScreen = find.byKey(const ValueKey<String>('settings-screen'));
    expect(settingsScreen, findsOneWidget);
    expect(
      find.descendant(of: settingsScreen, matching: find.text('Settings')),
      findsOneWidget,
    );
    expect(find.text('Export records as JSON'), findsOneWidget);
    expect(find.text('Manage Profile'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);

    await tester.tap(find.text('Manage Profile'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-screen-list')),
      findsOneWidget,
    );
    expect(find.text('My Profile'), findsOneWidget);
    expect(settingsScreen, findsNothing);

    await _chooseDrawerDestination(tester, AppDestination.settings);
    final signOutButton = find.text('Sign Out');
    await tester.ensureVisible(signOutButton);
    await tester.pumpAndSettle();
    await tester.tap(signOutButton);
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsWidgets);
    expect(find.text('New here? Create an account'), findsOneWidget);
    expect(find.byKey(_dashboardScreenKey), findsNothing);
  });

  testWidgets('wide layouts use the persistent sidebar for navigation',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    final wideNavigation =
        find.byKey(const ValueKey<String>('wide-navigation'));
    expect(wideNavigation, findsOneWidget);
    expect(find.byKey(_navDrawerButtonKey), findsNothing);
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);

    for (final destination in AppDestination.values) {
      expect(
        find.byKey(destination.navKey),
        findsOneWidget,
        reason: 'Expected ${destination.label} in the sidebar.',
      );
    }

    await tester.tap(find.byKey(AppDestination.settings.navKey));
    await tester.pumpAndSettle();
    final settingsScreen = find.byKey(const ValueKey<String>('settings-screen'));
    expect(settingsScreen, findsOneWidget);
    expect(
      find.descendant(of: settingsScreen, matching: find.text('Settings')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(AppDestination.profile.navKey));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-screen-list')),
      findsOneWidget,
    );
    expect(find.text('My Profile'), findsOneWidget);

    await tester.tap(find.byKey(AppDestination.addRecord.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Add Health Record'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('profile-screen-list')),
      findsOneWidget,
    );
    expect(find.text('My Profile'), findsOneWidget);
  });

  testWidgets('phone layouts use the drawer and stack paired form fields',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    expect(find.byKey(_navDrawerButtonKey), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('wide-navigation')), findsNothing);
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
    expect(find.text('Welcome, Priya'), findsOneWidget);

    await _openDrawer(tester);
    for (final destination in AppDestination.values) {
      expect(find.byKey(destination.navKey), findsOneWidget);
    }
    await tester.tap(find.byKey(AppDestination.addRecord.navKey));
    await tester.pumpAndSettle();

    expect(find.text('Add Health Record'), findsOneWidget);
    final hospitalTop = tester.getTopLeft(
      find.byKey(const ValueKey<String>('record-hospital-field')),
    );
    final doctorTop = tester.getTopLeft(
      find.byKey(const ValueKey<String>('record-doctor-field')),
    );
    expect(doctorTop.dx, equals(hospitalTop.dx));
    expect(doctorTop.dy, greaterThan(hospitalTop.dy));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(_dashboardScreenKey), findsOneWidget);
  });

  testWidgets('opens Blood Test Reports screen from All Records',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _openShortcutFromAllRecords(tester, 'Blood Test Reports (1)');

    expect(
      find.widgetWithText(AppBar, 'Blood Test Reports'),
      findsOneWidget,
    );
    expect(find.text('Hemoglobin: 14.2 g/dL'), findsOneWidget);
  });

  testWidgets('opens Prescriptions screen from All Records',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _openShortcutFromAllRecords(tester, 'Prescriptions (1)');

    expect(find.widgetWithText(AppBar, 'Prescriptions'), findsOneWidget);
    expect(find.text('Cetirizine 10 mg • At bedtime'), findsOneWidget);
  });

  testWidgets('opens X-Rays & Scans screen from All Records',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _openShortcutFromAllRecords(tester, 'X-Rays & Scans (1)');

    expect(find.widgetWithText(AppBar, 'X-Rays & Scans'), findsOneWidget);
    expect(find.text('X-Ray • Chest'), findsOneWidget);
  });

  testWidgets('opens Medical History screen from All Records',
      (WidgetTester tester) async {
    await _seedSignedInUser();
    await _pumpSignedInApp(tester);

    await _openShortcutFromAllRecords(tester, 'Medical History (3)');

    expect(find.widgetWithText(AppBar, 'Medical History'), findsOneWidget);
    expect(find.text('Hypertension (Father)'), findsOneWidget);
    expect(find.text('Seasonal Pollen Allergy'), findsOneWidget);
  });
}
