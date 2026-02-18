import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/flows/group_setup/steps/course_selection.dart';

class GroupDetailsStep extends StatefulWidget {
  final GroupNotifier notifier;
  final List<Category> availableCategories;
  final VoidCallback onNext;

  const GroupDetailsStep({
    super.key,
    required this.notifier,
    required this.onNext,
    required this.availableCategories,
  });

  @override
  State<GroupDetailsStep> createState() => _GroupDetailsStepState();
}

class _GroupDetailsStepState extends State<GroupDetailsStep> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _memberLimitController;

  @override
  void initState() {
    super.initState();
    final group = widget.notifier.group;

    _nameController = TextEditingController(text: group?.name ?? '');
    _memberLimitController = TextEditingController(
      text: (group?.memberLimit ?? 50).toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _memberLimitController.dispose();
    super.dispose();
  }

  void _syncToNotifier() {
    final name = _nameController.text.trim();
    final memberLimit = int.tryParse(_memberLimitController.text.trim()) ?? 50;

    widget.notifier.update(name: name, memberLimit: memberLimit);

    setState(() {});
  }

  void _showCategoryPicker() async {
    final selected = await showDialog<List<Category>>(
      context: context,
      builder: (context) => _CategoryPickerDialog(
        availableCategories: widget.availableCategories,
        selectedCategories: widget.notifier.group?.categories ?? [],
      ),
    );

    if (selected != null) {
      widget.notifier.update(categories: selected);
    }
  }

  bool get _isAcademicGroup {
    return widget.notifier.group?.type == GroupType.academic;
  }

  void _handleContinue() {
    if (!_formKey.currentState!.validate()) return;

    _syncToNotifier();
    final isAcademic = widget.notifier.group?.type == GroupType.academic;

    if (isAcademic) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SelectCourseAssignmentPage(notifier: widget.notifier),
        ),
      );
    } else {
      widget.onNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isWide = MediaQuery.of(context).size.width > 600;

    return ListenableBuilder(
      listenable: widget.notifier,
      builder: (context, _) {
        final currentGroup = widget.notifier.group;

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
                            onChanged: (_) => _syncToNotifier(),
                            decoration: InputDecoration(
                              labelText: 'Group Name',
                              hintText: 'e.g., Robotics Club',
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

                          Builder(
                            builder: (context) {
                              final currentType =
                                  currentGroup?.type ?? GroupType.regular;
                              final isLockedType =
                                  currentType == GroupType.academic;

                              return DropdownButtonFormField<GroupType>(
                                initialValue: isLockedType ? null : currentType,
                                decoration: InputDecoration(
                                  labelText: 'Group Type',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.category_outlined,
                                    color: colors.primary,
                                  ),
                                ),
                                items: isLockedType
                                    ? [
                                        DropdownMenuItem(
                                          value: currentType,
                                          child: Text(currentType.displayName),
                                        ),
                                      ]
                                    : GroupType.values
                                          .where((t) => t != GroupType.academic)
                                          .map((type) {
                                            return DropdownMenuItem(
                                              value: type,
                                              child: Text(type.displayName),
                                            );
                                          })
                                          .toList(),
                                onChanged: isLockedType
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          widget.notifier.update(type: value);
                                        }
                                      },
                                disabledHint: isLockedType
                                    ? Text(currentType.displayName)
                                    : null,
                                style: TextStyle(color: colors.onSurface),
                              );
                            },
                          ),

                          const SizedBox(height: 24),

                          InkWell(
                            onTap: _showCategoryPicker,
                            borderRadius: BorderRadius.circular(8),
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Categories',
                                hintText: 'Select categories',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: Icon(
                                  Icons.label_outlined,
                                  color: colors.primary,
                                ),
                                suffixIcon: Icon(
                                  Icons.arrow_drop_down,
                                  color: colors.onSurface.withAlpha(150),
                                ),
                              ),
                              child: (currentGroup?.categories ?? []).isEmpty
                                  ? Text(
                                      'Tap to select categories',
                                      style: TextStyle(
                                        color: colors.onSurface.withAlpha(120),
                                      ),
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: currentGroup!.categories.map((
                                        cat,
                                      ) {
                                        return Chip(
                                          label: Text(
                                            cat.name,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: colors.onPrimary,
                                            ),
                                          ),
                                          backgroundColor: colors.primary,
                                          deleteIcon: Icon(
                                            Icons.close,
                                            size: 16,
                                            color: colors.onPrimary,
                                          ),
                                          onDeleted: () {
                                            final newList = List<Category>.from(
                                              currentGroup.categories,
                                            )..remove(cat);
                                            widget.notifier.update(
                                              categories: newList,
                                            );
                                          },
                                        );
                                      }).toList(),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          TextFormField(
                            controller: _memberLimitController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _syncToNotifier(),
                            decoration: InputDecoration(
                              labelText: 'Member Limit',
                              hintText: 'Maximum number of members',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: Icon(
                                Icons.people_outline,
                                color: colors.primary,
                              ),
                              helperText: 'Default: 50',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Required';
                              }
                              final num = int.tryParse(v);
                              if (num == null) return 'Invalid number';
                              if (num < 2) return 'Min 2';
                              if (num > 500) return 'Max 500';
                              return null;
                            },
                            style: TextStyle(color: colors.onSurface),
                          ),
                          const SizedBox(height: 24),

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
                                    'Categories help others discover your group.',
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
                  onPressed: (_nameController.text.isNotEmpty)
                      ? widget.onNext
                      : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Continue to Members',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryPickerDialog extends StatefulWidget {
  final List<Category> availableCategories;
  final List<Category> selectedCategories;

  const _CategoryPickerDialog({
    required this.availableCategories,
    required this.selectedCategories,
  });

  @override
  State<_CategoryPickerDialog> createState() => _CategoryPickerDialogState();
}

class _CategoryPickerDialogState extends State<_CategoryPickerDialog> {
  late Set<int> _selectedIds;
  late List<Category> _filteredCategories;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.selectedCategories.map((c) => c.id).toSet();
    _filteredCategories = widget.availableCategories;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateFilter(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      if (_searchQuery.isEmpty) {
        _filteredCategories = widget.availableCategories;
      } else {
        _filteredCategories = widget.availableCategories
            .where(
              (cat) =>
                  cat.name.toLowerCase().contains(_searchQuery) ||
                  cat.description.toLowerCase().contains(_searchQuery),
            )
            .toList();
      }
    });
  }

  void _toggleCategory(int categoryId) {
    setState(() {
      if (_selectedIds.contains(categoryId)) {
        _selectedIds.remove(categoryId);
      } else {
        _selectedIds.add(categoryId);
      }
    });
  }

  List<Category> get _currentSelection {
    return widget.availableCategories
        .where((cat) => _selectedIds.contains(cat.id))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Select Categories',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search categories...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onChanged: _updateFilter,
            ),
            const SizedBox(height: 16),
            if (_selectedIds.isNotEmpty) ...[
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _currentSelection.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _currentSelection[index];
                    return Chip(
                      label: Text(
                        cat.name,
                        style: TextStyle(fontSize: 12, color: colors.onPrimary),
                      ),
                      backgroundColor: colors.primary,
                      onDeleted: () => _toggleCategory(cat.id),
                      deleteIconColor: colors.onPrimary,
                    );
                  },
                ),
              ),
              const Divider(height: 32),
            ],
            Expanded(
              child: _filteredCategories.isEmpty
                  ? Center(child: Text('No categories found'))
                  : ListView.builder(
                      itemCount: _filteredCategories.length,
                      itemBuilder: (context, index) {
                        final category = _filteredCategories[index];
                        return _CategoryTile(
                          category: category,
                          isSelected: _selectedIds.contains(category.id),
                          onToggle: () => _toggleCategory(category.id),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, _currentSelection),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                  ),
                  child: Text('Done (${_selectedIds.length})'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final Category category;
  final bool isSelected;
  final VoidCallback onToggle;

  const _CategoryTile({
    required this.category,
    required this.isSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CheckboxListTile(
      value: isSelected,
      onChanged: (_) => onToggle(),
      title: Text(category.name),
      subtitle: category.description.isNotEmpty
          ? Text(
              category.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurface.withAlpha(150),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            )
          : null,
      controlAffinity: ListTileControlAffinity.leading,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }
}
