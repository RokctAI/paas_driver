// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'package:base_sdk/src/database/app_database.dart';
import 'package:base_sdk/src/sync/sync_engine.dart';
import 'package:orders_sdk/src/manager/infrastructure/models/data/order_data.dart';
import 'package:orders_sdk/src/manager/infrastructure/models/data/user_data.dart';

/// Local-first records for manager-created (POS) orders, kept in base_sdk's
/// shared KV store (box `manager_orders`).
///
/// Same life cycle as merchants_sdk's `ManagerShopsLocalStore`: written
/// through on every `createOrder`, deleted again when the direct backend
/// call succeeds, kept as `pending_sync` when it does not. Unlike shops and
/// products the synced record is kept (with `backend_id`) rather than
/// removed at drain time — the POS keys on the local id throughout, so the
/// order simply gains its backend id and loses the pending badge.
class ManagerOrdersLocalStore {
  ManagerOrdersLocalStore._();

  static const String box = 'manager_orders';

  static AppDatabase get _db => AppDatabase();

  static Future<void> putPending(
    String localId,
    Map<String, dynamic> record,
  ) =>
      _db.putItem(box, localId, {
        ...record,
        'local_id': localId,
        'pending_sync': true,
        'synced': false,
        'needs_attention': false,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });

  static Future<Map<String, dynamic>?> get(String localId) =>
      _db.getItem(box, localId);

  static Future<void> delete(String localId) => _db.deleteItem(box, localId);

  static Future<void> markSynced(
    String localId, {
    String? backendId,
  }) async {
    final record = await _db.getItem(box, localId);
    if (record == null) return;
    record['pending_sync'] = false;
    record['synced'] = true;
    record['needs_attention'] = false;
    record.remove('sync_error');
    if (backendId != null) record['backend_id'] = backendId;
    await _db.putItem(box, localId, record);
  }

  static Future<void> markNeedsAttention(String localId, String error) async {
    final record = await _db.getItem(box, localId);
    if (record == null) return;
    record['pending_sync'] = false;
    record['needs_attention'] = true;
    record['sync_error'] = error;
    await _db.putItem(box, localId, record);
  }

  /// Records not yet reconciled with the backend (pending or parked).
  static Future<List<Map<String, dynamic>>> unsynced() async =>
      (await _db.getAll(box)).where((r) => r['synced'] != true).toList();

  /// [unsynced] as list rows for the manager's order queues merge; with
  /// [status] (a queue's wire status) only the rows that queue shows.
  static Future<List<OrderData>> unsyncedAsOrders({String? status}) async =>
      (await unsynced())
          .map(toOrderData)
          .where((o) => status == null || o.status == status)
          .toList();

  /// Moves a not-yet-synced sale to [wireStatus] on the device. The sync
  /// handler sends the record's status, not the one the op was queued with,
  /// so the sale reaches the backend in the state it is in when it syncs
  /// (Ray, 2026-10-12: "even temp orders they can move status and once
  /// synce they keep the status they in"). False when there is no such
  /// local sale, or it has already synced (move it on the backend instead).
  static Future<bool> setLocalStatus(String localId, String wireStatus) async {
    final record = await _db.getItem(box, localId);
    if (record == null || record['synced'] == true) return false;
    final order =
        (record['order'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    order['status'] = wireStatus;
    record['order'] = order;
    await _db.putItem(box, localId, record);
    return true;
  }

  /// The backend is holding this sale back (its shop is still pending
  /// approval). It stays queued, not parked: nothing for staff to fix.
  static Future<void> markHeld(String localId, String reason) async {
    final record = await _db.getItem(box, localId);
    if (record == null) return;
    record['pending_sync'] = true;
    record['needs_attention'] = false;
    record['sync_error'] = reason;
    await _db.putItem(box, localId, record);
  }

  /// Every `offline:<uuid>` token inside [json] — the temp entities this
  /// payload references (shop, products created offline).
  static Set<String> offlineTokensIn(String json) =>
      RegExp('$kOfflineIdPrefix[0-9a-fA-F-]+')
          .allMatches(json)
          .map((m) => m.group(0)!)
          .toSet();

  /// Outbox op ids that mint any of [tempIds] — the `dependsOn` parents for
  /// an op referencing those temp entities.
  static Future<List<String>> pendingOpIdsCreating(
    Iterable<String> tempIds,
  ) async {
    if (tempIds.isEmpty) return const [];
    final db = _db;
    final rows = await db.select(db.outboxTable).get();
    return [
      // tempIds column is a JSON list; substring containment is sound
      // because temp ids are globally unique prefixed uuid tokens.
      for (final row in rows)
        if (tempIds.any(row.tempIds.contains)) row.id,
    ];
  }

  /// Builds a queue row from a stored record. The record holds the
  /// `create_order` request map (write shape), so only the fields that shape
  /// carries are populated — enough for the list tile and its badge.
  ///
  /// The status is the ACTUAL status the record carries (a POS sale is
  /// created at its real state — an offline send-for-delivery sale HOLDS
  /// at 'ready' until the sync drains it; an in-store sale is already
  /// 'delivered'), falling back to 'new' for legacy records whose body
  /// never carried one.
  static OrderData toOrderData(Map<String, dynamic> record) {
    final order =
        (record['order'] as Map?)?.cast<String, dynamic>() ?? const {};
    final localId = (record['local_id'] ?? record['id'] ?? '').toString();
    final phone = order['phone']?.toString();
    return OrderData(
      status: _wireStatus(order['status']),
      deliveryType: order['delivery_type']?.toString(),
      deliveryDate: order['delivery_date']?.toString(),
      createdAt: record['created_at']?.toString(),
      user: phone == null ? null : UserData(phone: phone),
    )
      ..localId = localId
      ..pendingSync = record['synced'] != true
      ..needsAttention = record['needs_attention'] == true
      ..syncError = record['sync_error']?.toString();
  }

  /// The queue-row wire status for a stored create body's status value:
  /// bodies carry the legacy lowercase wire strings the queues key on
  /// ('new' / 'accepted' / 'ready' / 'on_a_way' / 'delivered'); absent or
  /// blank means the legacy pre-status body — 'new'.
  static String _wireStatus(Object? value) {
    final status = value?.toString().trim().toLowerCase() ?? '';
    return status.isEmpty ? 'new' : status;
  }
}
