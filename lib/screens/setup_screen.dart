import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/profile_provider.dart';
import '../utils/validators.dart';

/// First-run profile setup form.
///
/// The screen only validates the input and asks [profileProvider] to save it.
/// Navigation is left to the router guard in `app_router.dart`: once a profile
/// name is saved, the guard sends the user to `/catalog` by itself.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Show the inline error and stop if the name is empty or only spaces.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await ref
        .read(profileProvider.notifier)
        .saveProfileName(_nameController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileState = ref.watch(profileProvider).valueOrNull;
    final isSaving = profileState?.isSaving ?? false;
    final saveError = profileState?.saveError;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile Setup')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Welcome', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'Tell us your name so we can set up your profile.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  enabled: !isSaving,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Profile name',
                    hintText: 'e.g. Mohammed',
                  ),
                  validator: validateProfileName,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (saveError != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    saveError,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: isSaving ? null : _submit,
                  child: isSaving
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : Text(
                          saveError == null ? 'Save and continue' : 'Try again',
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
