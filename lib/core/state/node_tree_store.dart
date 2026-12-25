import 'dart:async';
import 'dart:collection';

import 'package:collection/collection.dart';
// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/db/app_database.dart';
import 'package:genexync/core/models/stock_node.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/db/app_database.dart';
// import 'package:gx_sync/core/models/stock_node.dart';

class NodeTreeStore {
  NodeTreeStore({required AppDatabase db, required String orgId}) {
    nodes = signal<List<StockNode>>(const []);
    terminals = signal<List<PosTerminal>>(const []);
    // Gene - Dec, 25, 2026: keep unfiltered node and terminal lists for setup reactivation
    allNodes = signal<List<StockNode>>(const []);
    allTerminals = signal<List<PosTerminal>>(const []);
    selectedNodeId = signal<String?>(null);
    activeTerminalId = signal<String?>(null);

    physicalNodes = computed(
      () => nodes.value.where((n) => !n.isSystem && n.isActive).toList(),
    );

    allPhysicalNodes = computed(
      () => allNodes.value.where((n) => !n.isSystem).toList(),
    );

    // Gene - Dec, 25, 2026: surface active nodes as roots when their parent is missing or inactive
    rootNodes = computed(() {
      final active = physicalNodes.value;
      final activeIds = {for (final n in active) n.id};
      return active
          .where((n) => n.parentId == null || !activeIds.contains(n.parentId))
          .toList();
    });
    // rootNodes = computed(
    //   () => physicalNodes.value.where((n) => n.parentId == null).toList(),
    // );

    childrenByParent = computed(() {
      final map = <String, List<StockNode>>{};
      for (final node in physicalNodes.value) {
        final parent = node.parentId;
        if (parent != null) {
          map.putIfAbsent(parent, () => []).add(node);
        }
      }
      return map;
    });

    activeTerminal = computed(() {
      final id = activeTerminalId.value;
      if (id == null) return null;
      return terminals.value.firstWhereOrNull((t) => t.id == id);
    });

    // When a POS terminal is active, inventory views follow its hybrid stockNodeId.
    activeStockNodeId = computed(
      () => activeTerminal.value?.stockNodeId ?? selectedNodeId.value,
    );

    _nodesSub = db.catalogDao.watchNodes(orgId).listen((list) {
      nodes.value = list;
    });
    _terminalsSub = db.catalogDao.watchTerminals(orgId).listen((list) {
      terminals.value = list;
    });
    _allNodesSub = db.catalogDao.watchAllNodes(orgId).listen((list) {
      allNodes.value = list;
    });
    _allTerminalsSub = db.catalogDao.watchAllTerminals(orgId).listen((list) {
      allTerminals.value = list;
    });
  }

  late final Signal<List<StockNode>> nodes;
  late final Signal<List<PosTerminal>> terminals;
  late final Signal<List<StockNode>> allNodes;
  late final Signal<List<PosTerminal>> allTerminals;
  late final Signal<String?> selectedNodeId;
  late final Signal<String?> activeTerminalId;

  late final Computed<List<StockNode>> physicalNodes;
  late final Computed<List<StockNode>> allPhysicalNodes;
  late final Computed<List<StockNode>> rootNodes;
  late final Computed<Map<String, List<StockNode>>> childrenByParent;
  late final Computed<PosTerminal?> activeTerminal;
  late final Computed<String?> activeStockNodeId;

  StreamSubscription<List<StockNode>>? _nodesSub;
  StreamSubscription<List<PosTerminal>>? _terminalsSub;
  StreamSubscription<List<StockNode>>? _allNodesSub;
  StreamSubscription<List<PosTerminal>>? _allTerminalsSub;

  void selectNode(String? nodeId) {
    batch(() {
      activeTerminalId.value = null;
      selectedNodeId.value = nodeId;
    });
  }

  void selectTerminal(String? terminalId) {
    activeTerminalId.value = terminalId;
  }

  Set<String> subtreeIdsOf(String rootNodeId) {
    final map = childrenByParent.value;
    final visited = <String>{rootNodeId};
    final queue = Queue<String>()..add(rootNodeId);
    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      for (final child in map[current] ?? const <StockNode>[]) {
        if (visited.add(child.id)) {
          queue.add(child.id);
        }
      }
    }
    return visited;
  }

  Future<void> dispose() async {
    await _nodesSub?.cancel();
    await _terminalsSub?.cancel();
    await _allNodesSub?.cancel();
    await _allTerminalsSub?.cancel();
  }
}
