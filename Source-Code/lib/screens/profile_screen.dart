import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/ride_store.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.onOpenSettings,
    required this.onProfileNameChanged,
  });

  final RideStore store;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onProfileNameChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, String> _settings = const {};
  Uint8List? _profilePhoto;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfile());
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await widget.store.getSettings();
      Uint8List? photo;
      String? photoError;
      final encodedImage = settings['profile_image'];
      if (encodedImage != null && encodedImage.isNotEmpty) {
        try {
          photo = base64Decode(encodedImage);
        } on FormatException catch (error) {
          photoError = 'Saved profile photo is invalid: $error';
        }
      }
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _profilePhoto = photo;
        _error = photoError;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your profile: $error';
        _loading = false;
      });
    }
  }

  Future<void> _editProfile() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _ProfileEditor(settings: _settings),
    );
    if (result == null) return;

    try {
      await widget.store.saveSettings(result);
      if (!mounted) return;
      setState(() {
        _settings = {..._settings, ...result};
        _error = null;
      });
      widget.onProfileNameChanged(result['profile_name']!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not save your profile: $error');
    }
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final encodedImage = base64Encode(bytes);
      await widget.store.saveSettings({'profile_image': encodedImage});
      if (!mounted) return;
      setState(() {
        _settings = {..._settings, 'profile_image': encodedImage};
        _profilePhoto = bytes;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not select or save your photo: $error');
    }
  }

  Future<void> _removeProfilePhoto() async {
    try {
      await widget.store.saveSettings({'profile_image': ''});
      if (!mounted) return;
      setState(() {
        _settings = {..._settings, 'profile_image': ''};
        _profilePhoto = null;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not remove your photo: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _settings['profile_name']?.trim();
    final displayName = name == null || name.isEmpty ? 'Cyclist' : name;
    final age = _settings['profile_age']?.trim();
    final preferences = _settings['cycling_preferences']?.trim();
    final photo = _profilePhoto;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: widget.onOpenSettings,
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 42,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              backgroundImage:
                                  photo == null ? null : MemoryImage(photo),
                              child: photo == null
                                  ? Icon(
                                      _avatarIcon(_settings['profile_avatar']),
                                      size: 42,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    )
                                  : null,
                            ),
                            Positioned(
                              right: -8,
                              bottom: -8,
                              child: IconButton.filled(
                                onPressed: _pickProfilePhoto,
                                tooltip: 'Choose profile photo',
                                icon: const Icon(Icons.camera_alt_outlined),
                              ),
                            ),
                          ],
                        ),
                        if (photo != null)
                          TextButton(
                            onPressed: _removeProfilePhoto,
                            child: const Text('Remove photo'),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          displayName,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (age != null && age.isNotEmpty)
                          Text('$age years old'),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _editProfile,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit profile'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.directions_bike_outlined),
                    title: const Text('Cycling preferences'),
                    subtitle: Text(
                      preferences == null || preferences.isEmpty
                          ? 'Add your preferred routes, riding style, or goals.'
                          : preferences,
                    ),
                    isThreeLine: true,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  TextButton.icon(
                    onPressed: _loadProfile,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({required this.settings});

  final Map<String, String> settings;

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _preferencesController;
  late String _avatar;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.settings['profile_name'] ?? '',
    );
    _ageController = TextEditingController(
      text: widget.settings['profile_age'] ?? '',
    );
    _preferencesController = TextEditingController(
      text: widget.settings['cycling_preferences'] ?? '',
    );
    _avatar = widget.settings['profile_avatar'] ?? 'bike';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _preferencesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop({
      'profile_name': _nameController.text.trim(),
      'profile_age': _ageController.text.trim(),
      'cycling_preferences': _preferencesController.text.trim(),
      'profile_avatar': _avatar,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your name.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _avatar,
                  decoration: const InputDecoration(labelText: 'Profile avatar'),
                  items: const [
                    DropdownMenuItem(value: 'bike', child: Text('Bicycle')),
                    DropdownMenuItem(value: 'road', child: Text('Route')),
                    DropdownMenuItem(
                      value: 'mountain',
                      child: Text('Mountain'),
                    ),
                    DropdownMenuItem(value: 'person', child: Text('Person')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _avatar = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Age (optional)',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final age = int.tryParse(value.trim());
                    if (age == null || age < 1 || age > 120) {
                      return 'Enter an age between 1 and 120.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _preferencesController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Cycling preferences',
                    hintText: 'Favourite routes, riding style, etc.',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}

IconData _avatarIcon(String? avatar) => switch (avatar) {
      'road' => Icons.route_rounded,
      'mountain' => Icons.terrain_rounded,
      'person' => Icons.person_rounded,
      _ => Icons.pedal_bike_rounded,
    };
