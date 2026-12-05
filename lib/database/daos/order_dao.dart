import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/orders_table.dart';
import '../tables/order_items_table.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [OrdersTable, OrderItemsTable])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  Future<List<OrdersTableData>> getAllOrders({String? storeId}) {
    final stmt = select(ordersTable)
      ..orderBy([(o) => OrderingTerm.desc(o.createdAt)]);
    if (storeId != null) {
      stmt.where((o) => o.storeId.equals(storeId));
    }
    return stmt.get();
  }

  Future<List<OrderItemsTableData>> getAllOrderItems() =>
      select(orderItemsTable).get();

  Future<List<OrderItemsTableData>> getOrderItemsForOrders(
      List<String> orderIds) {
    if (orderIds.isEmpty) return Future.value(const []);
    return (select(orderItemsTable)..where((i) => i.orderId.isIn(orderIds)))
        .get();
  }

  Future<void> insertOrder(OrdersTableCompanion order) =>
      into(ordersTable).insert(order);

  Future<void> insertOrderItem(OrderItemsTableCompanion item) =>
      into(orderItemsTable).insert(item);

  Future<void> updateOrderStatus(String orderId, String status) =>
      (update(ordersTable)..where((o) => o.id.equals(orderId)))
          .write(OrdersTableCompanion(status: Value(status)));
}
