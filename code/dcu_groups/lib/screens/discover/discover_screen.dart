import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/components/group_cards/group_card_list_item.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/db/db_group.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';
import 'dart:developer' as dev;

class DiscoverScreen extends StatefulWidget implements NavScreen {
  const DiscoverScreen({super.key});

  @override
  final String title = "Discover Groups";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/discover',
    navLabel: 'Discover',
    navIcon: Icons.explore,
  );

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Group> _groups = [];
  List<Category> _allCategories = [];
  List<int> _selectedCategoryIds = [];
<<<<<<< HEAD
=======
  GroupType? _selectedGroupType;
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  bool _isLoading = false;
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _searchGroups();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await GroupDatabase.instance.getCategories();
      setState(() {
        _allCategories = categories;
        _isLoadingCategories = false;
      });
    } catch (e) {
      dev.log('Error loading categories: $e', name: 'DiscoverScreen');
      setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _searchGroups() async {
    setState(() => _isLoading = true);

    try {
      final groups = await GroupDatabase.instance.discoverGroups(
        search: _searchController.text.trim().isEmpty
          ? null
          : _searchController.text.trim(),
        categoryIds: _selectedCategoryIds.isEmpty
          ? null
          : _selectedCategoryIds,
<<<<<<< HEAD
=======
        groupType: _selectedGroupType,
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
      );

      setState(() {
        _groups = groups;
        _isLoading = false;
      });
    } catch (e) {
      dev.log('Error searching groups: $e', name: 'DiscoverScreen');
      setState(() => _isLoading = false);
    }
  }

<<<<<<< HEAD
  void _toggleCategory(int categoryId) {
    setState(() {
      if (_selectedCategoryIds.contains(categoryId)) {
        _selectedCategoryIds.remove(categoryId);
      } else {
        _selectedCategoryIds.add(categoryId);
      }
    });
    _searchGroups();
  }

  void _clearFilters() {
    setState(() {
      _selectedCategoryIds.clear();
=======
  void _clearFilters() {
    setState(() {
      _selectedCategoryIds.clear();
      _selectedGroupType = null;
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
      _searchController.clear();
    });
    _searchGroups();
  }

<<<<<<< HEAD
=======
  bool get _hasActiveFilters =>
      _selectedCategoryIds.isNotEmpty || _selectedGroupType != null;

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search groups...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _searchGroups();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onChanged: (value) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (!mounted) return;
            if (_searchController.text == value) {
              _searchGroups();
            }
          });
        },
        onSubmitted: (_) => _searchGroups(),
      ),
    );
  }

<<<<<<< HEAD
  Widget _buildCategoryFilters() {
    if (_isLoadingCategories) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_allCategories.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filter by Category',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_selectedCategoryIds.isNotEmpty)
=======
  Future<void> _showCategoryDialog() async {
    final selected = List<int>.from(_selectedCategoryIds);
    final confirmed = await showDialog<List<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Filter by Category'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: _allCategories.map((cat) {
                    return CheckboxListTile(
                      title: Text(cat.name),
                      value: selected.contains(cat.id),
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selected.add(cat.id);
                          } else {
                            selected.remove(cat.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, <int>[]),
                child: const Text('Clear'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, selected),
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed != null) {
      setState(() => _selectedCategoryIds = confirmed);
      _searchGroups();
    }
  }

  Widget _buildCategoryButton() {
    final label = _selectedCategoryIds.isEmpty
        ? 'All Categories'
        : '${_selectedCategoryIds.length} Selected';
    return OutlinedButton.icon(
      icon: const Icon(Icons.category_outlined, size: 16),
      label: Text(label),
      onPressed: _allCategories.isEmpty ? null : _showCategoryDialog,
    );
  }

  Widget _buildFilters() {
    if (_isLoadingCategories) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_allCategories.isNotEmpty) ...[
                _buildCategoryButton(),
                const SizedBox(width: 8),
              ],
              if (_hasActiveFilters)
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Clear All'),
                ),
            ],
          ),
<<<<<<< HEAD
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: _allCategories.map((category) {
              final isSelected = _selectedCategoryIds.contains(category.id);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FilterChip(
                  label: Text(category.name),
                  selected: isSelected,
                  onSelected: (_) => _toggleCategory(category.id),
                  showCheckmark: true,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
      ],
=======
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<GroupType?>(
              segments: const [
                ButtonSegment(value: null, label: Text('All')),
                ButtonSegment(value: GroupType.clubSociety, label: Text('Clubs')),
                ButtonSegment(value: GroupType.regular, label: Text('Regular')),
              ],
              selected: {_selectedGroupType},
              onSelectionChanged: (Set<GroupType?> val) {
                setState(() => _selectedGroupType = val.first);
                _searchGroups();
              },
              showSelectedIcon: false,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
    );
  }

  Widget _buildGroupsList() {
    if (_isLoading) {
      return const Expanded(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_groups.isEmpty) {
      return Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withAlpha(125),
                ),
                const SizedBox(height: 16),
                Text(
                  'No groups found',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try adjusting your search or filters',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Expanded(
      child: RefreshIndicator(
        onRefresh: _searchGroups,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: _groups.length,
          itemBuilder: (context, index) {
            return GroupCardListItem(group: _groups[index]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveScaffold(
      title: widget.title,
      body: Column(
        children: [
          _buildSearchBar(),
<<<<<<< HEAD
          _buildCategoryFilters(),
=======
          _buildFilters(),
>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
          _buildGroupsList(),
        ],
      ),
      showFab: false,
    );
  }
}
