import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/async_value_view.dart';
import '../../core/design_tokens.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/responsive_body.dart';
import '../../models/equipment.dart';
import '../../models/exercise.dart';
import '../../models/muscle_group.dart';
import 'exercises_providers.dart';
import 'exercises_repository.dart';

/// Create when [exerciseId] is null, otherwise edit that exercise in place --
/// or, if it turns out to be a built-in exercise, show it read-only.
class ExerciseFormScreen extends ConsumerStatefulWidget {
  const ExerciseFormScreen({super.key, this.exerciseId});

  final int? exerciseId;

  @override
  ConsumerState<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends ConsumerState<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _instructionsController = TextEditingController();
  bool _tracksWeight = true;
  bool _tracksReps = true;
  bool _tracksDistance = false;
  bool _tracksDuration = false;
  bool _isCustom = true;
  Equipment? _equipment;
  Set<MuscleGroup> _primaryMuscles = {};
  Set<MuscleGroup> _secondaryMuscles = {};
  bool _submitting = false;
  String? _error;
  bool _loadedInitialValues = false;

  bool get _isEditing => widget.exerciseId != null;

  /// A built-in exercise that's already loaded is read-only -- everything
  /// else (a new exercise, or one that turns out to be custom) is editable.
  bool get _isReadOnly => _isEditing && _loadedInitialValues && !_isCustom;

  void _loadFrom(Exercise exercise) {
    if (_loadedInitialValues) return;
    _loadedInitialValues = true;
    _nameController.text = exercise.name;
    _instructionsController.text = exercise.instructions ?? '';
    _tracksWeight = exercise.tracksWeight;
    _tracksReps = exercise.tracksReps;
    _tracksDistance = exercise.tracksDistance;
    _tracksDuration = exercise.tracksDuration;
    _isCustom = exercise.isCustom;
    _equipment = exercise.equipment;
    _primaryMuscles = exercise.primaryMuscles.toSet();
    _secondaryMuscles = exercise.secondaryMuscles.toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // An exercise that tracks nothing has no fields to fill in when logging a
    // set, so it's refused here rather than saved unusable.
    if (!(_tracksWeight || _tracksReps || _tracksDistance || _tracksDuration)) {
      setState(() => _error = 'Track at least one of weight, reps, distance or duration.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final instructions = _instructionsController.text.trim();
    final exercise = Exercise(
      name: _nameController.text.trim(),
      tracksWeight: _tracksWeight,
      tracksReps: _tracksReps,
      tracksDistance: _tracksDistance,
      tracksDuration: _tracksDuration,
      equipment: _equipment,
      primaryMuscles: _primaryMuscles.toList(),
      secondaryMuscles: _secondaryMuscles.toList(),
      instructions: instructions.isEmpty ? null : instructions,
    );
    final repository = ref.read(exercisesRepositoryProvider);
    try {
      if (_isEditing) {
        await repository.update(widget.exerciseId!, exercise);
      } else {
        await repository.create(exercise);
      }
      ref.invalidate(exerciseListProvider);
      ref.invalidate(exercisePagingProvider);
      if (mounted) context.pop();
    } on ApiException catch (error) {
      setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save the exercise. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _delete() async {
    setState(() => _submitting = true);
    try {
      await ref.read(exercisesRepositoryProvider).delete(widget.exerciseId!);
      ref.invalidate(exerciseListProvider);
      ref.invalidate(exercisePagingProvider);
      if (mounted) context.pop();
    } on ApiException catch (error) {
      setState(() {
        _error = error.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditing ? 'Edit exercise' : 'New exercise';
    if (!_isEditing) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ResponsiveBody(child: _buildForm(context)),
      );
    }
    final exerciseAsync = ref.watch(exerciseProvider(widget.exerciseId!));
    // Hidden, not just disabled, until the exercise has loaded and turns out
    // to be custom -- a built-in exercise should never offer a delete
    // action at all (see `Exercise.isCustom`'s doc).
    final canDelete = exerciseAsync.valueOrNull?.isCustom ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (canDelete)
            IconButton(
              tooltip: 'Delete exercise',
              icon: const Icon(Icons.delete_outline),
              onPressed: _submitting ? null : _delete,
            ),
        ],
      ),
      body: ResponsiveBody(
        child: AsyncValueView(
          value: exerciseAsync,
          builder: (context, exercise) {
            _loadFrom(exercise);
            return _buildForm(context);
          },
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final readOnly = _isReadOnly;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (readOnly) ...[
            const InfoBanner(
              message:
                  'This is a built-in exercise and cannot be edited or deleted. '
                  'Add a custom exercise instead if you need something different.',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Name'),
            enabled: !readOnly,
            validator: (value) =>
                (value == null || value.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 16),
          Text('Tracks', style: Theme.of(context).textTheme.titleMedium),
          CheckboxListTile(
            title: const Text('Weight'),
            value: _tracksWeight,
            onChanged: readOnly ? null : (value) => setState(() => _tracksWeight = value ?? false),
          ),
          CheckboxListTile(
            title: const Text('Reps'),
            value: _tracksReps,
            onChanged: readOnly ? null : (value) => setState(() => _tracksReps = value ?? false),
          ),
          CheckboxListTile(
            title: const Text('Distance'),
            value: _tracksDistance,
            onChanged: readOnly
                ? null
                : (value) => setState(() => _tracksDistance = value ?? false),
          ),
          CheckboxListTile(
            title: const Text('Duration'),
            value: _tracksDuration,
            onChanged: readOnly
                ? null
                : (value) => setState(() => _tracksDuration = value ?? false),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _instructionsController,
            decoration: const InputDecoration(
              labelText: 'Instructions (optional)',
              hintText: 'How to do it, e.g. numbered steps. Markdown works.',
              alignLabelWithHint: true,
            ),
            enabled: !readOnly,
            minLines: 3,
            maxLines: 10,
            maxLength: 20000,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Equipment?>(
            initialValue: _equipment,
            decoration: const InputDecoration(labelText: 'Equipment'),
            items: [
              const DropdownMenuItem(value: null, child: Text('None')),
              for (final equipment in Equipment.values)
                DropdownMenuItem(value: equipment, child: Text(equipment.label)),
            ],
            onChanged: readOnly ? null : (value) => setState(() => _equipment = value),
          ),
          const SizedBox(height: 16),
          Text('Primary muscles', style: Theme.of(context).textTheme.titleMedium),
          _MuscleChipSelector(
            selected: _primaryMuscles,
            enabled: !readOnly,
            onChanged: (muscles) => setState(() => _primaryMuscles = muscles),
          ),
          const SizedBox(height: 16),
          Text('Secondary muscles', style: Theme.of(context).textTheme.titleMedium),
          _MuscleChipSelector(
            selected: _secondaryMuscles,
            enabled: !readOnly,
            onChanged: (muscles) => setState(() => _secondaryMuscles = muscles),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            ErrorBanner(message: _error!),
          ],
          if (!readOnly) ...[
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_isEditing ? 'Save' : 'Create'),
            ),
          ],
        ],
      ),
    );
  }
}

/// A `Wrap` of toggleable `FilterChip`s over every `MuscleGroup` -- used
/// once for primary muscles and once for secondary. The two selectors are
/// independent; a muscle picked in both is resolved server-side (primary
/// wins, see `dinatos_backend`'s `_muscle_rows`), not pre-empted here.
class _MuscleChipSelector extends StatelessWidget {
  const _MuscleChipSelector({
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final Set<MuscleGroup> selected;
  final bool enabled;
  final ValueChanged<Set<MuscleGroup>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final muscle in MuscleGroup.values)
          FilterChip(
            label: Text(muscle.label),
            selected: selected.contains(muscle),
            onSelected: enabled
                ? (value) =>
                      onChanged(value ? ({...selected, muscle}) : (selected.difference({muscle})))
                : null,
          ),
      ],
    );
  }
}
