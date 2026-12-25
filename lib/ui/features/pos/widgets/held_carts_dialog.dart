// Gene - Dec, 25, 2026: offline parked / held carts dialog (F8 hold, F9 recall)
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

Future<void> showHeldCartsDialog(
  BuildContext context,
  ActiveWorkspace workspace,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _HeldCartsDialog(workspace: workspace),
  );
}

class _HeldCartsDialog extends StatefulWidget {
  const _HeldCartsDialog({required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<_HeldCartsDialog> createState() => _HeldCartsDialogState();
}

class _HeldCartsDialogState extends State<_HeldCartsDialog> {
  final _labelCtrl = TextEditingController();

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workspace = widget.workspace;
    final sym = workspace.settingsStore.currencySymbol.value;

    return AlertDialog(
      title: const Text('Parked / Held Carts'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 460),
        child: SignalBuilder(
          builder: (context) {
            final held = workspace.posCartStore.heldCarts.value;
            final hasItems = workspace.posCartStore.cartLines.value.isNotEmpty;
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasItems) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('hold-cart-label'),
                            controller: _labelCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Hold Label (optional)',
                              hintText: 'Table 4 / Walk-in',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          key: const ValueKey('hold-cart-submit'),
                          onPressed: () async {
                            await workspace.posCartStore.holdCurrentCart(
                              label: _labelCtrl.text,
                            );
                            _labelCtrl.clear();
                          },
                          child: const Text('Park Current'),
                        ),
                      ],
                    ),
                    const Divider(height: 22),
                  ],
                  if (held.isEmpty)
                    Text(
                      'No held carts stored on this device.',
                      style: Theme.of(context).textTheme.bodySmall,
                    )
                  else
                    for (final cart in held)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: NeumorphicSurface(
                          recessed: true,
                          borderRadius: AppTheme.controlRadius,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cart.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${cart.itemCount} item(s) · ${GxFormatters.formatMinor(cart.totalMinor, symbol: sym)}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FilledButton(
                                    onPressed: () async {
                                      await workspace.posCartStore
                                          .recallHeldCart(cart);
                                      if (context.mounted) {
                                        Navigator.of(context).pop();
                                      }
                                    },
                                    child: const Text('Recall'),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete held cart',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => workspace.posCartStore
                                        .deleteHeldCart(cart.id),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
