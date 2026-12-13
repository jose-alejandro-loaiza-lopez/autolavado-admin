import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/wash_order.dart';
import '../controllers/order_history_controller.dart';
import '../widgets/date_range_selector.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/search_field.dart';
import 'order_receipt_screen.dart';

/// Historial de órdenes completadas.
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key, this.controller});

  final OrderHistoryController? controller;

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  OrderHistoryController? _controller;
  bool _ownsController = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final injected = widget.controller;
    if (injected != null) {
      _controller = injected;
    } else {
      final dependencies = AppScope.of(context);
      _controller = OrderHistoryController(
        getOrderHistory: dependencies.getOrderHistory,
        deleteOrder: dependencies.deleteOrder,
        getBusinessSettings: dependencies.getBusinessSettings,
        autoBackup: dependencies.autoBackup,
      );
      _ownsController = true;
    }

    _controller!.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildScaffold(context, controller),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    OrderHistoryController controller,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.setStartDate(DateTime.now()),
            tooltip: 'Hoy',
          ),
        ],
      ),
      body: _buildBody(context, controller),
    );
  }

  Widget _buildBody(BuildContext context, OrderHistoryController controller) {
    final orders = controller.visibleOrders;

    if (controller.isLoading && controller.orders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (controller.errorMessage != null && controller.orders.isEmpty) {
      return ErrorState(
        message: controller.errorMessage!,
        onRetry: controller.load,
      );
    }

    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          DateRangeSelector(
            startDate: controller.startDate,
            endDate: controller.endDate,
            onPickStart: () => _pickStartDate(controller),
            onPickEnd: () => _pickEndDate(controller),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: controller.statusFilter == null,
                onSelected: (_) => controller.setStatusFilter(null),
              ),
              ChoiceChip(
                label: const Text('Completadas'),
                selected: controller.statusFilter == OrderStatus.completed,
                onSelected: (_) =>
                    controller.setStatusFilter(OrderStatus.completed),
              ),
              ChoiceChip(
                label: const Text('Canceladas'),
                selected: controller.statusFilter == OrderStatus.canceled,
                onSelected: (_) =>
                    controller.setStatusFilter(OrderStatus.canceled),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SearchField(
            controller: _searchController,
            query: controller.query,
            onChanged: controller.search,
            hintText: 'Buscar por ticket, cliente o placa...',
          ),
          const SizedBox(height: 8),
          if (orders.isEmpty)
            EmptyState(
              icon: Icons.receipt_long,
              message: controller.query.trim().isEmpty
                  ? 'No hay órdenes en este periodo'
                  : 'No hay coincidencias para la búsqueda',
            )
          else ...[
            Row(
              children: [
                Text(
                  '${orders.length} orden(es)',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                Text(
                  controller.formatCurrency(controller.visibleTotal),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ...orders.map(
              (order) => _buildOrderTile(context, controller, order),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderTile(
    BuildContext context,
    OrderHistoryController controller,
    WashOrder order,
  ) {
    return Dismissible(
      key: ValueKey(order.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _confirmDelete(controller, order),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          title: Text(
            '${order.ticketNumber} · ${order.plate.isEmpty ? order.customerName : order.plate}',
          ),
          subtitle: Text(
            '${Formatters.dateTime(order.completedAt ?? order.createdAt)} · '
            '${order.status.label}',
          ),
          trailing: Text(
            controller.formatCurrency(order.total),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => OrderReceiptScreen(order: order)),
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(
    OrderHistoryController controller,
    WashOrder order,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar orden'),
        content: Text('¿Eliminar la orden ${order.ticketNumber}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm != true) return false;

    final result = await controller.delete(order);
    if (!mounted) return false;

    switch (result) {
      case Failure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      case Success<void>():
        break;
    }

    return false;
  }

  Future<void> _pickStartDate(OrderHistoryController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: controller.startDate,
      firstDate: DateTime(2020),
      lastDate: controller.endDate,
      helpText: 'Fecha inicial',
    );
    if (picked == null || !mounted) return;
    controller.setStartDate(picked);
  }

  Future<void> _pickEndDate(OrderHistoryController controller) async {
    final now = DateTime.now();
    final initial = controller.endDate.isAfter(now) ? now : controller.endDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: controller.startDate,
      lastDate: now,
      helpText: 'Fecha final',
    );
    if (picked == null || !mounted) return;
    controller.setEndDate(picked);
  }
}
