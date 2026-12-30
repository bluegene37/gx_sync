// Gene - Dec, 30, 2026: Settings card for thermal printer / cash drawer profile and current user's floor PIN
import 'package:flutter/services.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/services/esc_pos_encoder.dart';
import 'package:genexync/core/services/printer/printer_transport.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/utils/pin_hasher.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:signals_flutter/signals_flutter.dart';

class PrinterAndPinsCard extends StatefulWidget {
  const PrinterAndPinsCard({super.key, required this.workspace});

  final ActiveWorkspace workspace;

  @override
  State<PrinterAndPinsCard> createState() => _PrinterAndPinsCardState();
}

class _PrinterAndPinsCardState extends State<PrinterAndPinsCard> {
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '9100');
  final _pinCtrl = TextEditingController();

  PrinterTransportMode _mode = PrinterTransportMode.spooler;
  ThermalPaperWidth _paperWidth = ThermalPaperWidth.mm80;
  bool _kickDrawer = false;
  bool _hydrated = false;
  bool _savingPrinter = false;
  bool _testingPrinter = false;
  bool _savingPin = false;
  List<OrgMemberPin> _memberPins = const [];

  @override
  void initState() {
    super.initState();
    _loadPins();
  }

  Future<void> _loadPins() async {
    final pins = await widget.workspace.db.serialKitDao.getOrgMemberPins(
      widget.workspace.org.id,
    );
    if (mounted) setState(() => _memberPins = pins);
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  void _hydrate(PrinterProfile profile) {
    if (_hydrated) return;
    _hydrated = true;
    _mode = profile.mode;
    _hostCtrl.text = profile.host;
    _portCtrl.text = '${profile.port}';
    _paperWidth = profile.paperWidth;
    _kickDrawer = profile.kickDrawerOnCash;
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  PrinterProfile _buildProfileFromForm() {
    final parsedPort = int.tryParse(_portCtrl.text.trim()) ?? 9100;
    return PrinterProfile(
      mode: _mode,
      host: _hostCtrl.text.trim(),
      port: (parsedPort > 0 && parsedPort <= 65535) ? parsedPort : 9100,
      paperWidth: _paperWidth,
      kickDrawerOnCash: _kickDrawer,
    );
  }

  Future<void> _savePrinter() async {
    final port = int.tryParse(_portCtrl.text.trim()) ?? 9100;
    if (_mode == PrinterTransportMode.tcpRaw && _hostCtrl.text.trim().isEmpty) {
      _showSnack('Enter the printer IP address or hostname.');
      return;
    }
    if (port <= 0 || port > 65535) {
      _showSnack('Port must be between 1 and 65535.');
      return;
    }
    setState(() => _savingPrinter = true);
    try {
      await widget.workspace.settingsStore.setPrinterProfile(
        _buildProfileFromForm(),
      );
      _showSnack('Thermal printer settings saved on this device.');
    } finally {
      if (mounted) setState(() => _savingPrinter = false);
    }
  }

  Future<void> _testPrint() async {
    final profile = _buildProfileFromForm();
    setState(() => _testingPrinter = true);
    try {
      if (profile.mode == PrinterTransportMode.spooler) {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            pageFormat: profile.paperWidth == ThermalPaperWidth.mm58
                ? PdfPageFormat.roll57
                : PdfPageFormat.roll80,
            build: (_) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('GENEXYNC PRINTER TEST'),
                pw.Text(widget.workspace.org.name),
                pw.Text(
                  'Width: ${profile.paperWidth == ThermalPaperWidth.mm58 ? '58mm' : '80mm'}',
                ),
              ],
            ),
          ),
        );
        final pdfBytes = await doc.save();
        await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
        return;
      }
      final bytes = EscPosEncoder.encodeTestPrintBytes(
        width: profile.paperWidth,
        title: '${widget.workspace.org.name} TEST',
        appendCashDrawerKick: profile.kickDrawerOnCash,
      );
      await ThermalPrinterTransport.sendBytes(profile: profile, bytes: bytes);
      _showSnack('Test print sent.');
    } catch (err) {
      _showSnack('Test print failed: ${GxFormatters.friendlyError(err)}');
    } finally {
      if (mounted) setState(() => _testingPrinter = false);
    }
  }

  Future<void> _sendDrawerKick() async {
    final profile = _buildProfileFromForm();
    setState(() => _testingPrinter = true);
    try {
      await ThermalPrinterTransport.sendBytes(
        profile: profile,
        bytes: EscPosEncoder.cashDrawerKickBytes(),
      );
      _showSnack('Cash drawer kick pulse sent.');
    } catch (err) {
      _showSnack('Drawer kick failed: ${GxFormatters.friendlyError(err)}');
    } finally {
      if (mounted) setState(() => _testingPrinter = false);
    }
  }

  Future<void> _setMyPin() async {
    final userId = widget.workspace.resolvedCurrentUserId;
    if (userId == null) {
      _showSnack('Sign in first to configure your floor PIN.');
      return;
    }
    final pin = _pinCtrl.text.trim();
    if (!PinHasher.isValidPinFormat(pin)) {
      _showSnack('Floor PIN must be 4 to 8 digits.');
      return;
    }
    setState(() => _savingPin = true);
    try {
      final salt = PinHasher.generateSalt();
      final hash = PinHasher.hashPin(pin: pin, salt: salt);
      await widget.workspace.runAdminAction(
        (admin) => admin.setOrgMemberPin(
          orgId: widget.workspace.org.id,
          targetUserId: userId,
          pinSalt: salt,
          pinHashSha256: hash,
        ),
      );
      _pinCtrl.clear();
      await _loadPins();
      _showSnack('Floor PIN updated and synced.');
    } catch (err) {
      _showSnack('PIN update failed: ${GxFormatters.friendlyError(err)}');
    } finally {
      if (mounted) setState(() => _savingPin = false);
    }
  }

  Future<void> _clearMyPin() async {
    final userId = widget.workspace.resolvedCurrentUserId;
    if (userId == null) return;
    setState(() => _savingPin = true);
    try {
      await widget.workspace.runAdminAction(
        (admin) => admin.clearOrgMemberPin(
          orgId: widget.workspace.org.id,
          targetUserId: userId,
        ),
      );
      _pinCtrl.clear();
      await _loadPins();
      _showSnack('Floor PIN cleared.');
    } catch (err) {
      _showSnack('Clear PIN failed: ${GxFormatters.friendlyError(err)}');
    } finally {
      if (mounted) setState(() => _savingPin = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final statusColors = GenexyncStatusColors.of(context);
    final ws = widget.workspace;
    final userId = ws.resolvedCurrentUserId;

    return SignalBuilder(
      builder: (context) {
        final profile = ws.settingsStore.printerProfile.value;
        _hydrate(profile);

        return NeumorphicSurface(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Thermal Printer, Cash Drawer & Floor PIN',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('save-printer-profile-btn'),
                    onPressed: _savingPrinter ? null : _savePrinter,
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: Text(
                      _savingPrinter ? 'Saving...' : 'Save Printer Profile',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Configure receipt hardware for this station and manage your offline floor override PIN.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Printer Transport Mode',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<PrinterTransportMode>(
                showSelectedIcon: false,
                segments: [
                  for (final m in PrinterTransportMode.values)
                    ButtonSegment(value: m, label: Text(m.label)),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) => setState(() => _mode = sel.first),
              ),
              if (_mode == PrinterTransportMode.tcpRaw) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextFormField(
                        key: const ValueKey('printer-host-input'),
                        controller: _hostCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Printer IP / Host',
                          hintText: '192.168.1.50',
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: TextFormField(
                        key: const ValueKey('printer-port-input'),
                        controller: _portCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Port',
                          hintText: '9100',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Paper Width',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<ThermalPaperWidth>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThermalPaperWidth.mm58,
                    label: Text('58mm'),
                  ),
                  ButtonSegment(
                    value: ThermalPaperWidth.mm80,
                    label: Text('80mm'),
                  ),
                ],
                selected: {_paperWidth},
                onSelectionChanged: (sel) =>
                    setState(() => _paperWidth = sel.first),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const ValueKey('printer-kick-drawer-switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto-kick cash drawer on cash sales'),
                subtitle: const Text(
                  'Appends ESC p drawer pulse when printing cash receipts over TCP 9100 or Web Serial.',
                ),
                value: _kickDrawer,
                onChanged: (v) => setState(() => _kickDrawer = v),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('test-print-btn'),
                    onPressed: _testingPrinter ? null : _testPrint,
                    icon: const Icon(Icons.print_outlined, size: 16),
                    label: const Text('Test Print'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('kick-drawer-btn'),
                    onPressed: _testingPrinter ? null : _sendDrawerKick,
                    icon: const Icon(Icons.point_of_sale_outlined, size: 16),
                    label: const Text('Kick Drawer'),
                  ),
                ],
              ),
              const Divider(height: 24),
              Builder(
                builder: (context) {
                  final pins = _memberPins;
                  final hasMine =
                      userId != null && pins.any((p) => p.userId == userId);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            'My Floor PIN (${ws.org.role})',
                            style: theme.textTheme.titleSmall,
                          ),
                          GenexyncStatusBadge(
                            label: hasMine ? 'PIN Active' : 'No PIN Set',
                            color: hasMine
                                ? statusColors.synced
                                : statusColors.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Used to unlock a locked POS register or approve manager overrides offline.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 220,
                            child: TextFormField(
                              key: const ValueKey('my-floor-pin-input'),
                              controller: _pinCtrl,
                              obscureText: true,
                              maxLength: 8,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                labelText: '4-8 Digit PIN',
                                counterText: '',
                                isDense: true,
                              ),
                            ),
                          ),
                          FilledButton(
                            key: const ValueKey('set-my-pin-btn'),
                            onPressed: _savingPin ? null : _setMyPin,
                            child: Text(hasMine ? 'Update PIN' : 'Set PIN'),
                          ),
                          if (hasMine)
                            OutlinedButton(
                              key: const ValueKey('clear-my-pin-btn'),
                              onPressed: _savingPin ? null : _clearMyPin,
                              child: const Text('Clear PIN'),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
