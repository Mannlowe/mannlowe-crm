import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/providers/providers.dart';

/// Edit name, phone, address and (mock) profile photo.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  int? _photoSeed;
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_seeded) return;
    _seeded = true;
    final u = ref.data.user(ref.session.user.id) ?? ref.session.user;
    _name.text = u.name;
    _phone.text = u.phone;
    _address.text = u.address;
    _photoSeed = u.photoSeed;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final name = _name.text.trim().isEmpty ? ref.session.user.name : _name.text;
    final picked = await FormSheet.show<int>(
      context,
      title: 'Profile photo',
      subtitle: 'Demo picker – no photo is read from your device.',
      builder: (sheet) => Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.lg,
        children: [
          for (var seed = 0; seed < 8; seed++)
            Semantics(
              button: true,
              label: 'Photo ${seed + 1}',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(sheet).pop(seed),
                child: UserAvatar(name: name, seed: seed, size: 64, ring: seed == _photoSeed),
              ),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _photoSeed = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await ref.actions.run(
      context,
      (s, a) => s.updateProfile(actor: a, name: _name.text, phone: _phone.text, address: _address.text, photoSeed: _photoSeed),
      success: 'Profile updated',
    );
    if (ok && mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.data.user(ref.session.user.id) ?? ref.session.user;
    return AppScaffold(
      title: 'Edit profile',
      bottomBar: PrimaryButton(label: 'Save changes', onPressed: _save),
      body: Form(
        key: _form,
        child: ListView(
          padding: pagePadding(context),
          children: [
            Center(
              child: Column(
                children: [
                  UserAvatar(name: u.name, seed: _photoSeed, size: 88, ring: true),
                  TextButton.icon(onPressed: _pickPhoto, icon: const Icon(Icons.photo_camera_outlined, size: 18), label: const Text('Change photo')),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(controller: _name, label: 'Full name', textCapitalization: TextCapitalization.words, validator: (v) => Validators.required(v, 'Name')),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _phone, label: 'Phone', keyboardType: TextInputType.phone, validator: Validators.phone),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _address, label: 'Address', maxLines: 3, minLines: 2),
            const SizedBox(height: AppSpacing.md),
            AppTextField(label: 'Email', initialValue: u.email, enabled: false),
            const SizedBox(height: AppSpacing.xs),
            Text('Your sign-in email is managed by an administrator.', style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
