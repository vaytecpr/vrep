import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class QuickEditOrderModal extends StatefulWidget {
  final String orderId;
  final String currentProblem;
  final String currentCondition;
  final String currentStatus;
  final String currentParts;

  const QuickEditOrderModal({
    super.key,
    required this.orderId,
    required this.currentProblem,
    required this.currentCondition,
    required this.currentStatus,
    required this.currentParts,
  });

  @override
  State<QuickEditOrderModal> createState() => _QuickEditOrderModalState();
}

class _QuickEditOrderModalState extends State<QuickEditOrderModal> {
  late TextEditingController _problemController;
  late TextEditingController _conditionController;
  List<TextEditingController> _partsControllers = [];
  late String _selectedStatus;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _problemController = TextEditingController(text: widget.currentProblem);
    _conditionController = TextEditingController(text: widget.currentCondition);
    _selectedStatus = widget.currentStatus;

    // Inicializar lista de repuestos desde el string guardado
    if (widget.currentParts.isNotEmpty) {
      _partsControllers = widget.currentParts
          .split('\n')
          .map((part) => TextEditingController(text: part))
          .toList();
    } else {
      _partsControllers = [TextEditingController()];
    }
  }

  @override
  void dispose() {
    _problemController.dispose();
    _conditionController.dispose();
    for (var controller in _partsControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _hasChanges() {
    final currentPartsString = _partsControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .join('\n');

    return _problemController.text != widget.currentProblem ||
        _conditionController.text != widget.currentCondition ||
        _selectedStatus != widget.currentStatus ||
        currentPartsString != widget.currentParts;
  }

  Future<bool> _showDiscardDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Discard Changes?"),
            content: const Text(
                "You have unsaved changes. Are you sure you want to discard them?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("KEEP EDITING")),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child:
                    const Text("DISCARD", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _saveChanges() async {
    // Unir todos los repuestos no vacíos con saltos de línea
    final partsString = _partsControllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .join('\n');

    setState(() => _isSaving = true);
    try {
      await MySQLDirectService().execute(
          "UPDATE orders SET problem = :prob, deviceCondition = :cond, status = :stat, partsUsed = :parts WHERE orderId = :id",
          {
            'prob': _problemController.text.trim(),
            'cond': _conditionController.text.trim(),
            'stat': _selectedStatus,
            'parts': partsString,
            'id': widget.orderId,
          });

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Error saving: $e"), backgroundColor: Colors.red));
      }
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isTablet = size.width > 700;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (!_hasChanges()) {
          Navigator.pop(context);
          return;
        }
        final discard = await _showDiscardDialog();
        if (discard && context.mounted) Navigator.pop(context);
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isTablet ? 850 : 500),
        child: AlertDialog(
          title: Text("Quick Edit Service Info",
              style:
                  textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  decoration: const InputDecoration(
                    labelText: "Order Status",
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    "pending",
                    "in_progress",
                    "on_hold",
                    "completed",
                    "cancelled"
                  ]
                      .map((status) => DropdownMenuItem(
                            value: status,
                            child:
                                Text(status.replaceAll('_', ' ').toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedStatus = val!),
                ),
                const SizedBox(height: 16),
                if (isTablet)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _problemController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                              labelText: "Reported Problem",
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _conditionController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                              labelText: "Diagnosis / Condition",
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  )
                else ...[
                  TextField(
                    controller: _problemController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: "Reported Problem",
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _conditionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: "Diagnosis / Condition",
                        border: OutlineInputBorder()),
                  ),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text("Parts / Spares Used",
                      style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant)),
                ),
                const SizedBox(height: 8),
                if (isTablet)
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: _partsControllers
                        .asMap()
                        .entries
                        .map((entry) => SizedBox(
                              width: 380,
                              child: _buildPartItem(entry.key, entry.value),
                            ))
                        .toList(),
                  )
                else
                  ..._partsControllers
                      .asMap()
                      .entries
                      .map((entry) => _buildPartItem(entry.key, entry.value)),
                TextButton.icon(
                  onPressed: () => setState(
                      () => _partsControllers.add(TextEditingController())),
                  icon: const Icon(Icons.add),
                  style: TextButton.styleFrom(
                      foregroundColor: colorScheme.primary),
                  label: const Text("ADD ANOTHER PART"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.maybePop(context),
              child: const Text("CANCEL"),
            ),
            FilledButton(
              onPressed: _isSaving ? null : _saveChanges,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.primary,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("SAVE CHANGES"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartItem(int idx, TextEditingController controller) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
            child: Text("${idx + 1}",
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: "Enter part name...",
                isDense: true,
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            icon:
                Icon(Icons.delete_outline, color: colorScheme.error, size: 20),
            onPressed: () {
              final String removedText = controller.text;
              final int removedIdx = idx;
              final bool wasClearedOnly = _partsControllers.length == 1;

              setState(() {
                if (wasClearedOnly) {
                  _partsControllers[0].clear();
                } else {
                  _partsControllers.removeAt(idx);
                }
              });

              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      "Removed: ${removedText.isEmpty ? 'Empty part' : (removedText.length > 20 ? '${removedText.substring(0, 20)}...' : removedText)}"),
                  action: SnackBarAction(
                    label: "UNDO",
                    onPressed: () {
                      if (!mounted) return;
                      setState(() {
                        if (wasClearedOnly) {
                          _partsControllers[0].text = removedText;
                        } else {
                          _partsControllers.insert(removedIdx,
                              TextEditingController(text: removedText));
                        }
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
