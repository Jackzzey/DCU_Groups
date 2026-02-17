import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:flutter/material.dart';

class IdentityStep extends StatefulWidget {
  final UserNotifier userNotifier;
  final VoidCallback onNext;

  const IdentityStep({
    super.key,
    required this.userNotifier,
    required this.onNext,
  });

  @override
  State<IdentityStep> createState() => _IdentityStepState();
}

class _IdentityStepState extends State<IdentityStep> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  int? _age;
  String? _pronouns;
  bool _showCustomPronounField = false;
  late VoidCallback _listener;

  final List<String> _commonPronouns = [
    'he/him',
    'she/her',
    'they/them',
    'ze/zir',
    'Custom',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();

    final user = widget.userNotifier.user;
    if (user != null) {
      _setFieldsFromUser(user);
    }

    _listener = () {
      final user = widget.userNotifier.user;
      if (user != null && mounted) {
        setState(() => _setFieldsFromUser(user));
      }
    };

    widget.userNotifier.addListener(_listener);
  }

  void _setFieldsFromUser(UserModel user) {
    _nameController.text = user.displayName;
    _age = user.age;
    _pronouns = user.pronouns;
    _showCustomPronounField =
        _pronouns != null && !_commonPronouns.contains(_pronouns);
  }

  bool get _isValid => _nameController.text.trim().isNotEmpty && _age != null;

  void _updateUser() {
    if (widget.userNotifier.user == null) return;

    widget.userNotifier.updateUser((UserModel user) {
      user.displayName = _nameController.text;
      user.age = _age;
      user.pronouns = _pronouns;
      return user;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    widget.userNotifier.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userNotifier.user == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 600;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Identity',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tell us a bit about yourself',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface.withAlpha(150),
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: SingleChildScrollView(
              child: Card(
                color: colors.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.onSurface.withAlpha(30)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(isWide ? 32 : 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: 'Display Name',
                          hintText: 'Enter your name',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: Icon(
                            Icons.person_outlined,
                            color: colors.primary,
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Display name is required'
                            : null,
                        style: TextStyle(color: colors.onSurface),
                      ),
                      const SizedBox(height: 24),

                      DropdownButtonFormField<int>(
                        initialValue:
                            (_age != null && _age! >= 18 && _age! <= 100)
                            ? _age
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Age',
                          hintText: 'Select your age',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: Icon(
                            Icons.cake_outlined,
                            color: colors.primary,
                          ),
                        ),
                        dropdownColor: colors.surface,
                        style: TextStyle(color: colors.onSurface),
                        items: List.generate(
                          83,
                          (i) => DropdownMenuItem(
                            value: i + 18,
                            child: Text('${i + 18} years old'),
                          ),
                        ),
                        onChanged: (v) => setState(() => _age = v),
                        validator: (v) => v == null ? 'Age is required' : null,
                      ),
                      const SizedBox(height: 24),

                      Text(
                        'Pronouns (Optional)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _commonPronouns.map((pronoun) {
                          final isSelected =
                              _pronouns == pronoun ||
                              (pronoun == 'Custom' && _showCustomPronounField);
                          return FilterChip(
                            label: Text(
                              pronoun,
                              style: TextStyle(
                                color: isSelected
                                    ? colors.onPrimary
                                    : colors.onSurface,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (pronoun == 'Custom') {
                                  _showCustomPronounField = selected;
                                  if (!selected) _pronouns = null;
                                } else {
                                  _showCustomPronounField = false;
                                  _pronouns = selected ? pronoun : null;
                                }
                              });
                            },
                            selectedColor: colors.primary.withAlpha(200),
                            checkmarkColor: colors.onPrimary,
                            backgroundColor: colors.onSurface.withAlpha(30),
                          );
                        }).toList(),
                      ),
                      if (_showCustomPronounField) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: 'Custom Pronouns',
                            hintText: 'e.g., xe/xem',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            prefixIcon: Icon(
                              Icons.edit_outlined,
                              color: colors.primary,
                            ),
                          ),
                          initialValue:
                              _pronouns != null &&
                                  !_commonPronouns.contains(_pronouns)
                              ? _pronouns
                              : null,
                          onChanged: (v) => setState(() {
                            _pronouns = v.isEmpty ? null : v;
                          }),
                          style: TextStyle(color: colors.onSurface),
                        ),
                      ],

                      const SizedBox(height: 32),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colors.primary.withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colors.primary.withAlpha(70),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outlined,
                              color: colors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Your display name will be visible to other group members',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isValid
                  ? () {
                      if (_formKey.currentState!.validate()) {
                        _updateUser();
                        widget.onNext();
                      }
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Continue', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
