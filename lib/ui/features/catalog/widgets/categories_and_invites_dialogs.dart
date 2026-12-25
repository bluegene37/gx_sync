// Gene - Dec, 25, 2026: modular dialogs for product categories, team invitations, and UOM edit/delete
import 'package:flutter/services.dart';
import 'package:genexync/core/models/org_invitation.dart';
import 'package:genexync/core/models/org_member.dart';
import 'package:genexync/core/models/product_catalog.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showCreateCategoryDialog(
  BuildContext context,
  ActiveWorkspace ws,
) async {
  var code = '';
  var name = '';
  var colorHex = '#1D4ED8';
  String? errorText;

  const palette = [
    ('#1D4ED8', 'Blue'),
    ('#046C4E', 'Green'),
    ('#92400E', 'Amber'),
    ('#B91C1C', 'Crimson'),
    ('#6D28D9', 'Violet'),
    ('#0F766E', 'Teal'),
  ];

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Add Product Category'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const ValueKey('cat-code-field'),
                autofocus: true,
                onChanged: (v) {
                  code = v;
                  if (errorText != null) setDialogState(() => errorText = null);
                },
                decoration: InputDecoration(
                  labelText: 'Category Code',
                  hintText: 'DAIRY',
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('cat-name-field'),
                onChanged: (v) => name = v,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'Chilled Dairy',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in palette)
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: colorHex == entry.$1,
                      onSelected: (_) =>
                          setDialogState(() => colorHex = entry.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (code.trim().isEmpty || name.trim().isEmpty) {
                setDialogState(() => errorText = 'Code and name are required.');
                return;
              }
              Navigator.of(context).pop(true);
            },
            child: const Text('Create Category'),
          ),
        ],
      ),
    ),
  );

  if (saved != true) return;
  try {
    await ws.runAdminAction(
      (admin) => admin.createProductCategory(
        orgId: ws.org.id,
        code: code,
        name: name,
        colorHex: colorHex,
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Category "${name.trim()}" created.')),
    );
  } catch (err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Create category failed: ${GxFormatters.friendlyError(err)}',
        ),
      ),
    );
  }
}

Future<void> showEditUomDialog(
  BuildContext context,
  ActiveWorkspace ws,
  ProductUom uom,
) async {
  var nameText = uom.name;
  var priceText = uom.sellPriceMinor == null
      ? ''
      : (uom.sellPriceMinor! / 100).toStringAsFixed(2);
  var defaultReceive = uom.isDefaultReceive;
  var defaultSell = uom.isDefaultSell;
  String? errorText;

  final action = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text('Edit UOM (${uom.uomCode} x${uom.multiplierToBase})'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: nameText,
                onChanged: (v) => nameText = v,
                decoration: InputDecoration(
                  labelText: 'Display Name',
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: priceText,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (v) => priceText = v,
                decoration: const InputDecoration(
                  labelText: 'Pack Sell Price (blank = base x multiplier)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Default for Receiving'),
                value: defaultReceive,
                onChanged: (v) => setDialogState(() => defaultReceive = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Default for POS Selling'),
                value: defaultSell,
                onChanged: (v) => setDialogState(() => defaultSell = v),
              ),
            ],
          ),
        ),
        actions: [
          if (uom.multiplierToBase > 1)
            TextButton(
              onPressed: () => Navigator.of(context).pop('delete'),
              child: const Text('Delete UOM'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('cancel'),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameText.trim().isEmpty) {
                setDialogState(() => errorText = 'Name is required.');
                return;
              }
              if (priceText.trim().isNotEmpty &&
                  (GxFormatters.parseMinor(priceText) ?? -1) < 0) {
                setDialogState(() => errorText = 'Enter a valid price >= 0.');
                return;
              }
              Navigator.of(context).pop('save');
            },
            child: const Text('Save UOM'),
          ),
        ],
      ),
    ),
  );

  if (action == null || action == 'cancel') return;
  try {
    if (action == 'delete') {
      await ws.runAdminAction(
        (admin) => admin.deleteProductUom(orgId: ws.org.id, uomId: uom.id),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Deleted UOM ${uom.uomCode}.')));
    } else {
      final parsedPrice = priceText.trim().isEmpty
          ? null
          : GxFormatters.parseMinor(priceText);
      await ws.runAdminAction(
        (admin) => admin.updateProductUom(
          orgId: ws.org.id,
          uomId: uom.id,
          name: nameText.trim(),
          sellPriceMinor: parsedPrice,
          isDefaultReceive: defaultReceive,
          isDefaultSell: defaultSell,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Updated UOM ${uom.uomCode}.')));
    }
  } catch (err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('UOM action failed: ${GxFormatters.friendlyError(err)}'),
      ),
    );
  }
}

Future<OrgInvitation?> showInviteMemberDialog(
  BuildContext context,
  ActiveWorkspace ws,
  List<StockNode> physicalNodes,
) async {
  final roles = ws.org.role == 'owner'
      ? OrgMember.supportedRoles
      : OrgMember.supportedRoles.where((r) => r != 'owner').toList();

  var email = '';
  var role = 'cashier';
  String? scopedNodeId = physicalNodes.firstOrNull?.id;
  String? errorText;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        final needsScope = role == 'location_manager' || role == 'cashier';
        return AlertDialog(
          title: const Text('Invite Team Member'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('invite-email-field'),
                  autofocus: true,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (v) {
                    email = v;
                    if (errorText != null) {
                      setDialogState(() => errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Teammate Email',
                    hintText: 'cashier@example.com',
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: [
                    for (final r in roles)
                      DropdownMenuItem(value: r, child: Text(r)),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => role = v);
                  },
                ),
                if (needsScope) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: physicalNodes.any((n) => n.id == scopedNodeId)
                        ? scopedNodeId
                        : physicalNodes.firstOrNull?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Assigned Branch / Node Scope',
                    ),
                    items: [
                      for (final n in physicalNodes)
                        DropdownMenuItem<String?>(
                          value: n.id,
                          child: Text(
                            '${n.name} (${n.code})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setDialogState(() => scopedNodeId = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('create-invite-submit'),
              onPressed: () {
                final clean = email.trim();
                if (!clean.contains('@') || !clean.contains('.')) {
                  setDialogState(
                    () => errorText = 'Enter a valid email address.',
                  );
                  return;
                }
                if (needsScope && scopedNodeId == null) {
                  setDialogState(
                    () => errorText = 'Select an assigned branch or node.',
                  );
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Generate Invite Code'),
            ),
          ],
        );
      },
    ),
  );

  if (confirmed != true) return null;
  try {
    final inv = await ws.runAdminAction(
      (admin) => admin.createOrgInvitation(
        orgId: ws.org.id,
        email: email.trim(),
        role: role,
        scopedNodeId: (role == 'location_manager' || role == 'cashier')
            ? scopedNodeId
            : null,
      ),
    );
    if (!context.mounted) return inv;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Invitation Created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Share this invite code with ${inv.email}:'),
            const SizedBox(height: 10),
            NeumorphicSurface(
              recessed: true,
              borderRadius: AppTheme.controlRadius,
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SelectableText(
                    inv.inviteCode,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy invite code',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: inv.inviteCode)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    return inv;
  } catch (err) {
    if (!context.mounted) return null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Invite failed: ${GxFormatters.friendlyError(err)}'),
      ),
    );
    return null;
  }
}
