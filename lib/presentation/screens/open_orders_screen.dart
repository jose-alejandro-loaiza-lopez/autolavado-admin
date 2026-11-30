import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_scope.dart';
import '../../core/result/result.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/order_status.dart';
import '../../domain/entities/wash_order.dart';
import '../controllers/open_orders_controller.dart';
import '../widgets/charge_order_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/search_field.dart';
import '../widgets/stat_card.dart';
import 'new_order_screen.dart';
import 'order_receipt_screen.dart';

/// Pantalla principal: órdenes abiertas del autolavado.
class OpenOrdersScreen extends StatefulWidget {
  const OpenOrdersScreen({super.key, this.showFab = true, this.controller});

  final bool showFab;
  final OpenOrdersController? controller;

  @override
  State<OpenOrdersScreen> createState() => _OpenOrdersScreenState();
}

class _OpenOrdersScreenState extends State<OpenOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();

  OpenOrdersController? _controller;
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
      _controller = OpenOrdersController(
        getOpenOrders: dependencies.getOpenOrders,
        startOrder: dependencies.startOrder,
        completeOrder: dependencies.completeOrder,
        cancelOrder: dependencies.cancelOrder,
        deleteOrder: dependencies.deleteOrder,
        getBusinessSettings: dependencies.getBusinessSettings,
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildScaffold(context, controller),
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    OpenOrdersController controller,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
      ),
      body: _buildBody(context, controller),
      floatingActionButton: widget.showFab
          ? FloatingActionButton.extended(
              onPressed: () => _openNewOrder(context),
              icon: const Icon(Icons.add),
              label: const Text('Nueva orden'),
            )
          : null,
    );
  }

  Widget _buildBody(
    BuildContext context,
    OpenOrdersController controller,
  ) {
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
        padding: const EdgeInsets.all(8),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.pending_actions,
                    label: 'Órdenes abiertas',
                    value: '${controller.pendingCount}',
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatCard(
                    icon: Icons.attach_money,
                    label: 'Total estimado',
                    value: controller.formatCurrency(controller.openTotal),
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SearchField(
            controller: _searchController,
            query: controller.query,
            onChanged: controller.search,
            hintText: 'Buscar por ticket, cliente o placa...',
          ),
          const SizedBox(height: 4),
          if (controller.visibleOrders.isEmpty)
            EmptyState(
              icon: Icons.local_car_wash,
              message: controller.isSearching
                  ? 'No hay coincidencias para la búsqueda'
                  : 'No hay órdenes abiertas',
            )
          else
            ...controller.visibleOrders.map(
              (order) => _buildOrderCard(context, controller, order),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    OpenOrdersController controller,
    WashOrder order,
  ) {
    final statusColor = order.status == OrderStatus.inProgress
        ? Colors.blue
        : Colors.orange;
    final services = order.items
        .map((item) => '${item.quantity}× ${item.serviceName}')
        .join(', ');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _charge(context, controller, order),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Chip(
                    label: Text(
                      order.status.label,
                      style: const TextStyle(fontSize: 11),
                    ),
                    backgroundColor: statusColor.withValues(alpha: 0.15),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.ticketNumber,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) =>
                        _onAction(context, controller, order, value),
                    itemBuilder: (_) => [
                      if (order.status == OrderStatus.pending)
                        const PopupMenuItem(
                          value: 'start',
                          child: Text('Iniciar'),
                        ),
                      const PopupMenuItem(
                        value: 'charge',
                        child: Text('Cobrar'),
                      ),
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Text('Cancelar'),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Eliminar'),
                      ),
                    ],
                  ),
                ],
              ),
              if (order.customerName.isNotEmpty ||
                  order.plate.isNotEmpty ||
                  order.customerPhone.isNotEmpty)
                Text(
                  [order.customerName, order.customerPhone, order.plate]
                      .where((text) => text.isNotEmpty)
                      .join(' · '),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              const SizedBox(height: 4),
              Text(
                services,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.timer_outlined, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    Formatters.duration(controller.elapsedFor(order)),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  Text(
                    controller.formatCurrency(order.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    OpenOrdersController controller,
    WashOrder order,
    String action,
  ) async {
    switch (action) {
      case 'start':
        await _run(context, () => controller.start(order));
      case 'charge':
        await _charge(context, controller, order);
      case 'cancel':
        await _confirmCancel(context, controller, order);
      case 'delete':
        await _confirmDelete(context, controller, order);
    }
  }

  Future<void> _charge(
    BuildContext context,
    OpenOrdersController controller,
    WashOrder order,
  ) async {
    final input = await showDialog<ChargeOrderResult>(
      context: context,
      builder: (_) => ChargeOrderDialog(
        order: order,
        settings: controller.settings,
      ),
    );
    if (input == null || !mounted) return;

    final result = await controller.complete(
      order,
      paymentMethod: input.paymentMethod,
      discount: input.discount,
      notes: input.notes,
    );
    if (!mounted || !context.mounted) return;

    switch (result) {
      case Success<WashOrder>(:final value):
        _showMessage('Orden ${order.ticketNumber} cobrada');
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OrderReceiptScreen(order: value),
          ),
        );
      case Failure<WashOrder>(:final error):
        _showMessage(error.message);
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    OpenOrdersController controller,
    WashOrder order,
  ) async {
    final confirm = await _confirm(
      context,
      title: 'Cancelar orden',
      message: '¿Cancelar la orden ${order.ticketNumber}?',
      confirmLabel: 'Cancelar orden',
    );
    if (confirm != true || !mounted) return;
    final result = await controller.cancel(order);
    if (!mounted) return;
    _showResult(result, success: 'Orden cancelada');
  }

  Future<void> _confirmDelete(
    BuildContext context,
    OpenOrdersController controller,
    WashOrder order,
  ) async {
    final confirm = await _confirm(
      context,
      title: 'Eliminar orden',
      message: '¿Eliminar definitivamente ${order.ticketNumber}?',
      confirmLabel: 'Eliminar',
    );
    if (confirm != true || !mounted) return;
    final result = await controller.delete(order);
    if (!mounted) return;
    switch (result) {
      case Success<void>():
        _showMessage('Orden eliminada');
      case Failure<void>(:final error):
        _showMessage(error.message);
    }
  }

  Future<void> _run(
    BuildContext context,
    Future<Result<WashOrder>> Function() action,
  ) async {
    final result = await action();
    if (!mounted) return;
    _showResult(result, success: 'Orden actualizada');
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              confirmLabel,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showResult(Result<WashOrder> result, {required String success}) {
    switch (result) {
      case Success<WashOrder>():
        _showMessage(success);
      case Failure<WashOrder>(:final error):
        _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openNewOrder(BuildContext context) async {
    final created = await Navigator.of(context).push<WashOrder>(
      MaterialPageRoute(builder: (_) => const NewOrderScreen()),
    );
    if (!mounted || !context.mounted) return;
    if (created != null) {
      _showMessage('Orden ${created.ticketNumber} creada');
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderReceiptScreen(order: created),
        ),
      );
    }
    if (mounted) _controller?.load();
  }
}
