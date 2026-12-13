import 'package:material_ui/material_ui.dart';

import '../../core/di/app_scope.dart';
import '../../domain/repositories/wash_order_repository.dart';
import '../controllers/order_report_controller.dart';
import '../widgets/date_range_selector.dart';
import '../widgets/error_state.dart';
import '../widgets/stat_card.dart';

/// Reportes de ingresos del autolavado.
class OrderReportsScreen extends StatefulWidget {
  const OrderReportsScreen({super.key, this.controller});

  final OrderReportController? controller;

  @override
  State<OrderReportsScreen> createState() => _OrderReportsScreenState();
}

class _OrderReportsScreenState extends State<OrderReportsScreen> {
  OrderReportController? _controller;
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
      _controller = OrderReportController(
        getOrderReport: dependencies.getOrderReport,
        getBusinessSettings: dependencies.getBusinessSettings,
      );
      _ownsController = true;
    }

    _controller!.load();
  }

  @override
  void dispose() {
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
    OrderReportController controller,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        surfaceTintColor: Colors.transparent,
      ),
      body: _buildBody(context, controller),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OrderReportController controller,
  ) {
    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.errorMessage != null) {
      return ErrorState(
        message: controller.errorMessage!,
        onRetry: controller.load,
      );
    }

    final report = controller.report;
    if (report == null) {
      return const Center(child: Text('Sin datos'));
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.attach_money,
                  label: 'Ingresos',
                  value: controller.formatCurrency(report.summary.total),
                  color: Colors.green,
                  large: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.check_circle,
                  label: 'Órdenes',
                  value: '${report.summary.count}',
                  color: Colors.blue,
                  large: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.receipt,
                  label: 'Ticket promedio',
                  value: controller.formatCurrency(report.summary.averageTicket),
                  color: Colors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.account_balance,
                  label: 'Impuestos',
                  value: controller.formatCurrency(report.summary.tax),
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildGroupCard(
            context,
            controller,
            'Ventas brutas por servicio',
            report.byService,
          ),
          _buildGroupCard(
            context,
            controller,
            'Ingresos por categoría',
            report.byCategory,
          ),
          _buildGroupCard(
            context,
            controller,
            'Ingresos por método de pago',
            report.byPaymentMethod,
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(
    BuildContext context,
    OrderReportController controller,
    String title,
    List<OrderIncomeGroup> groups,
  ) {
    if (groups.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...groups.map(
              (group) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(group.name),
                subtitle: Text('${group.count} registro(s)'),
                trailing: Text(
                  controller.formatCurrency(group.total),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickStartDate(OrderReportController controller) async {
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

  Future<void> _pickEndDate(OrderReportController controller) async {
    final now = DateTime.now();
    final initial = controller.endDate.isAfter(now)
        ? now
        : controller.endDate;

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
