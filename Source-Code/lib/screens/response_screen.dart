import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ResponseScreen extends StatefulWidget {
  const ResponseScreen({super.key});

  @override
  State<ResponseScreen> createState() => _ResponseScreenState();
}

class _ResponseScreenState extends State<ResponseScreen> {
  static const String _contactsKey = 'response_emergency_contacts';
  static const List<_ContactType> _contactTypes = <_ContactType>[
    _ContactType(
      id: 'local_emergency',
      title: 'Local emergency services',
      subtitle: 'Police, fire, or ambulance',
      icon: Icons.emergency_outlined,
    ),
    _ContactType(
      id: 'trusted_person',
      title: 'Trusted person',
      subtitle: 'Family member or friend',
      icon: Icons.person_outline,
    ),
    _ContactType(
      id: 'healthcare',
      title: 'Healthcare provider',
      subtitle: 'Doctor, clinic, or hospital',
      icon: Icons.local_hospital_outlined,
    ),
  ];
  static const List<_Supply> _supplies = <_Supply>[
    _Supply('Drinking water', Icons.water_drop_outlined),
    _Supply(
      'Shelf-stable food and a manual can opener',
      Icons.restaurant_outlined,
    ),
    _Supply(
      'Essential medicines and a first-aid kit',
      Icons.medication_outlined,
    ),
    _Supply('Flashlight and spare batteries', Icons.flashlight_on_outlined),
    _Supply(
      'Charged power bank and charging cables',
      Icons.battery_charging_full,
    ),
    _Supply('Battery or hand-crank radio', Icons.radio_outlined),
    _Supply(
      'Warm clothing, sturdy shoes, and a blanket',
      Icons.checkroom_outlined,
    ),
    _Supply(
      'Hygiene supplies and sanitation items',
      Icons.clean_hands_outlined,
    ),
    _Supply(
      'Copies of important documents and some cash',
      Icons.description_outlined,
    ),
  ];
  static const List<_IncidentGuide> _guides = <_IncidentGuide>[
    _IncidentGuide(
      title: 'Flood',
      icon: Icons.flood_outlined,
      steps: <String>[
        'Follow official alerts and evacuate when authorities instruct you to.',
        'Move to higher ground. Never walk, swim, or drive through floodwater.',
        'Stay away from bridges and fast-moving water; floodwater may hide hazards.',
        'If safe to do so, switch off electricity before water enters. Do not touch wet electrical equipment.',
        'Return only when authorities say it is safe, and avoid contaminated water.',
      ],
    ),
    _IncidentGuide(
      title: 'Fire',
      icon: Icons.local_fire_department_outlined,
      steps: <String>[
        'Raise the alarm, leave immediately, and use stairs rather than lifts.',
        'Stay low if there is smoke. Close doors behind you if this is safe.',
        'Once outside, move well away and call your local emergency number.',
        'Never re-enter a burning building. If trapped, close doors, block smoke gaps, and signal for help.',
        'Use an extinguisher only for a small, contained fire if you are trained and have a clear exit.',
      ],
    ),
    _IncidentGuide(
      title: 'Earthquake',
      icon: Icons.vibration_outlined,
      steps: <String>[
        'Drop, cover, and hold on. Protect your head and neck.',
        'Stay indoors away from windows; do not use lifts during shaking.',
        'If outside, move to an open area away from buildings, trees, and power lines.',
        'After shaking stops, expect aftershocks and follow official instructions.',
        'If near the coast after strong or long shaking, move to higher ground in case of a tsunami.',
      ],
    ),
    _IncidentGuide(
      title: 'Severe weather and other incidents',
      icon: Icons.thunderstorm_outlined,
      steps: <String>[
        'Monitor official local alerts and follow evacuation or shelter instructions.',
        'For high winds or lightning, shelter indoors away from windows; avoid isolated trees and open areas.',
        'If told to shelter, choose a sturdy interior room and keep your emergency kit nearby.',
        'Keep roads clear for responders and check on others only when it is safe.',
        'Do not return to damaged areas until authorities confirm they are safe.',
      ],
    ),
  ];

  final Map<String, String> _contactNumbers = <String, String>{};
  final Set<String> _checkedSupplies = <String>{};

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String? savedContacts = preferences.getString(_contactsKey);
    if (!mounted || savedContacts == null) return;

    final Map<String, dynamic> decoded =
        jsonDecode(savedContacts) as Map<String, dynamic>;
    setState(() {
      _contactNumbers
        ..clear()
        ..addAll(
          decoded.map(
            (String key, dynamic value) => MapEntry(key, value as String),
          ),
        );
    });
  }

  Future<void> _editContact(_ContactType contact) async {
    final TextEditingController controller = TextEditingController(
      text: _contactNumbers[contact.id] ?? '',
    );
    final String? number = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(contact.title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone number',
            hintText: 'Enter a number for your area',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (number == null) return;
    final String normalizedNumber = number.trim();
    setState(() {
      if (normalizedNumber.isEmpty) {
        _contactNumbers.remove(contact.id);
      } else {
        _contactNumbers[contact.id] = normalizedNumber;
      }
    });

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.setString(_contactsKey, jsonEncode(_contactNumbers));
  }

  Future<void> _copyNumber(String number) async {
    await Clipboard.setData(ClipboardData(text: number));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Phone number copied')));
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Response guide')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            Text(
              'Be ready. Stay safe.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Use official local alerts and instructions. Conditions can change quickly.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Card(
              color: colors.errorContainer,
              child: ListTile(
                leading: Icon(
                  Icons.warning_amber_rounded,
                  color: colors.onErrorContainer,
                ),
                title: Text(
                  'Immediate danger?',
                  style: TextStyle(color: colors.onErrorContainer),
                ),
                subtitle: Text(
                  'Get to safety first, then call your local emergency number.',
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionHeading(context, 'Emergency contacts'),
            const SizedBox(height: 8),
            Text(
              'Add local numbers and keep them available offline.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            ..._contactTypes.map((contact) {
              final String? number = _contactNumbers[contact.id];
              return Card(
                child: ListTile(
                  leading: Icon(contact.icon, color: colors.primary),
                  title: Text(contact.title),
                  subtitle: Text(
                    number ?? contact.subtitle,
                    style: number == null
                        ? null
                        : TextStyle(color: colors.onSurfaceVariant),
                  ),
                  trailing: number == null
                      ? IconButton(
                          tooltip: 'Add phone number',
                          onPressed: () => _editContact(contact),
                          icon: const Icon(Icons.add),
                        )
                      : PopupMenuButton<String>(
                          tooltip: 'Contact options',
                          onSelected: (String action) {
                            if (action == 'copy') {
                              _copyNumber(number);
                            } else {
                              _editContact(contact);
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                const PopupMenuItem<String>(
                                  value: 'copy',
                                  child: Text('Copy number'),
                                ),
                                const PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Text('Edit number'),
                                ),
                              ],
                        ),
                ),
              );
            }),
            const SizedBox(height: 20),
            _sectionHeading(context, 'Incident guides'),
            const SizedBox(height: 8),
            ..._guides.map(
              (guide) => Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  leading: Icon(guide.icon, color: colors.primary),
                  title: Text(guide.title),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: <Widget>[
                    for (int index = 0; index < guide.steps.length; index++)
                      _GuideStep(number: index + 1, text: guide.steps[index]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _sectionHeading(context, 'Essential supply checklist'),
            const SizedBox(height: 8),
            Text(
              'Prepare supplies for everyone in your household, including pets and any specific medical needs.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: <Widget>[
                  for (final _Supply supply in _supplies)
                    CheckboxListTile(
                      value: _checkedSupplies.contains(supply.name),
                      onChanged: (bool? checked) {
                        setState(() {
                          if (checked ?? false) {
                            _checkedSupplies.add(supply.name);
                          } else {
                            _checkedSupplies.remove(supply.name);
                          }
                        });
                      },
                      secondary: Icon(supply.icon, color: colors.primary),
                      title: Text(supply.name),
                      controlAffinity: ListTileControlAffinity.trailing,
                      dense: true,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(BuildContext context, String title) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$number.',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _ContactType {
  const _ContactType({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

class _IncidentGuide {
  const _IncidentGuide({
    required this.title,
    required this.icon,
    required this.steps,
  });

  final String title;
  final IconData icon;
  final List<String> steps;
}

class _Supply {
  const _Supply(this.name, this.icon);

  final String name;
  final IconData icon;
}
