import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../providers/delivery_address_provider.dart';
import 'package:chawa/app/theme/chawa_colors.dart';


/// Reusable modal helper for Delivery Address selection and creation.
/// Guaranteed to use `useRootNavigator: true` and proper `SafeArea` + `viewInsets` bottom padding
/// so that the bottom navigation bar or keyboard NEVER covers the buttons!
class DeliveryAddressModal {
  static void showSelector(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.colors.surfaceVariant,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final addresses =
              ref.watch(deliveryAddressListProvider).valueOrNull ?? [];
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Delivery Addresses',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.colors.textSecondary,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select where you want your order delivered:',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: addresses.length,
                        separatorBuilder: (c, i) => const SizedBox(height: 10),
                        itemBuilder: (c, i) {
                          final addr = addresses[i];
                          return _buildAddressOption(context, ctx, ref, addr);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Future.delayed(const Duration(milliseconds: 200), () {
                            if (context.mounted) {
                              showAddEdit(context);
                            }
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: AppColors.primary.withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.add_location_alt, size: 20),
                        label: const Text(
                          'Add New Delivery Address',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static Widget _buildAddressOption(
    BuildContext parentContext,
    BuildContext ctx,
    WidgetRef ref,
    DeliveryAddressModel addr,
  ) {
    final isSelected = addr.isSelected;
    return InkWell(
      onTap: () {
        final addrs = ref.read(deliveryAddressListProvider).valueOrNull ?? [];
        ref.read(deliveryAddressNotifierProvider).selectAddress(addr.id, addrs);
        Navigator.of(ctx).pop();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? ctx.colors.primarySurface : ctx.colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : ctx.colors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected ? AppColors.primary : ctx.colors.textTertiary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : ctx.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          addr.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? Colors.black
                                : ctx.colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          addr.street,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: ctx.colors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${addr.area} • Phone: ${addr.phone}',
                    style: TextStyle(
                      fontSize: 12,
                      color: ctx.colors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                size: 18,
                color: ctx.colors.textSecondary,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Future.delayed(const Duration(milliseconds: 200), () {
                  if (parentContext.mounted) {
                    showAddEdit(parentContext, existing: addr);
                  }
                });
              },
            ),
            if (!isSelected)
              IconButton(
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: AppColors.destructive,
                ),
                onPressed: () {
                  ref
                      .read(deliveryAddressNotifierProvider)
                      .deleteAddress(addr.id);
                },
              ),
          ],
        ),
      ),
    );
  }

  static void showAddEdit(
    BuildContext context, {
    DeliveryAddressModel? existing,
  }) {
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Home');
    final streetCtrl = TextEditingController(text: existing?.street ?? '');
    final areaCtrl = TextEditingController(text: existing?.area ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.colors.surfaceVariant,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (context, ref, _) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              left: 20,
              right: 20,
              top: 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        existing == null ? 'Add New Address' : 'Edit Address',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: context.colors.textSecondary,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Label (e.g. Home, Office, Work)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: streetCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Street Address / House / Road',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: areaCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Area & City (e.g. Gulshan 2, Dhaka)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact Number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        final label = labelCtrl.text.trim();
                        final street = streetCtrl.text.trim();
                        final area = areaCtrl.text.trim();
                        final phone = phoneCtrl.text.trim();

                        if (label.isEmpty || street.isEmpty || area.isEmpty || phone.isEmpty) {
                          ChawaSnackbar.show(context, message: 'Please fill all fields with valid information.', type: SnackbarType.error);return;
                        }

                        if (existing == null) {
                          final addrs =
                              ref
                                  .read(deliveryAddressListProvider)
                                  .valueOrNull ??
                              [];
                          ref
                              .read(deliveryAddressNotifierProvider)
                              .addAddress(
                                label: label,
                                street: street,
                                area: area,
                                phone: phone,
                                currentList: addrs,
                              );
                        } else {
                          ref
                              .read(deliveryAddressNotifierProvider)
                              .updateAddress(
                                id: existing.id,
                                label: label,
                                street: street,
                                area: area,
                                phone: phone,
                              );
                        }
                        Navigator.of(ctx).pop();
                        ChawaSnackbar.show(
                          context,
                          message: existing == null
                              ? 'Address added & selected!'
                              : 'Address updated!',
                          type: SnackbarType.success,
                        );
                      },
                      child: Text(
                        existing == null
                            ? 'Save & Select Address'
                            : 'Update Address',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
