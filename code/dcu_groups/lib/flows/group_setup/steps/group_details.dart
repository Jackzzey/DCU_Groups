import 'package:flutter/material.dart';

class GroupDetailsStep extends StatefulWidget {
  final Future<void> Function(String name, int? moodleGroupingId) onNext;

  const GroupDetailsStep({super.key, required this.onNext});

  @override
  State<GroupDetailsStep> createState() => _GroupDetailsStepState();
}

class _GroupDetailsStepState extends State<GroupDetailsStep> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _moodleIdController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _moodleIdController.dispose();
    super.dispose();
  }

  bool get _isValid => _nameController.text.trim().isNotEmpty;

  Future<void> _handleContinue() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final name = _nameController.text.trim();
      final moodleId = int.tryParse(_moodleIdController.text.trim());

      await widget.onNext(name, moodleId);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 600;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Group Details',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Set up the basic information for your new group',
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
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Group Name',
                          hintText: 'e.g., Group A',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: Icon(
                            Icons.group_outlined,
                            color: colors.primary,
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Group name is required'
                            : null,
                        style: TextStyle(color: colors.onSurface),
                      ),
                      const SizedBox(height: 24),
                      // will likely set programatically through other methods
                      TextFormField(
                        controller: _moodleIdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Moodle Grouping ID (Optional)',
                          hintText: 'Enter numerical ID from Moodle',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: Icon(
                            Icons.school_outlined,
                            color: colors.primary,
                          ),
                        ),
                        validator: (v) {
                          if (v != null &&
                              v.isNotEmpty &&
                              int.tryParse(v) == null) {
                            return 'Must be a valid number';
                          }
                          return null;
                        },
                        style: TextStyle(color: colors.onSurface),
                      ),

                      const SizedBox(height: 32),

                      // Info Box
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
                                'The Moodle ID helps sync your group with your university modules.',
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
              onPressed: (_isValid && !_isSubmitting) ? _handleContinue : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Continue to Members',
                      style: TextStyle(fontSize: 16),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
