import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/data_view.dart';
import '../../auth/presentation/auth_cubit.dart';
import '../domain/tables_repository.dart';
import 'table_card.dart';
import 'tables_cubit.dart';

class TablesPage extends StatelessWidget {
  const TablesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TablesCubit(context.read<TablesRepository>()),
      child: const _TablesView(),
    );
  }
}

class _TablesView extends StatelessWidget {
  const _TablesView();

  Future<void> _onTap(BuildContext context, RestaurantTable table) async {
    final cubit = context.read<TablesCubit>();
    final user = context.read<AuthCubit>().state.user!;
    final canOperate = user.can('table:operate');
    switch (table.status) {
      case 'AVAILABLE' when canOperate:
        final guests = await showModalBottomSheet<int>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          backgroundColor: Colors.white,
          builder: (_) => _OpenTableSheet(table: table, canOrder: user.can('order:create')),
        );
        if (guests == null || !context.mounted) return;
        final opened = await runAction(context, () => cubit.openTable(table.id, guests));
        if (opened && context.mounted && user.can('order:create')) {
          context.push('/orders/new?tableId=${table.id}&table=${table.number}&pax=$guests');
        }
      case 'NEEDS_CLEANING' when canOperate:
        await runAction(context, () => cubit.markClean(table.id), success: 'Meja ${table.number} siap dipakai lagi.');
      case 'OCCUPIED':
        await showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          backgroundColor: Colors.white,
          builder: (_) => _OccupiedSheet(table: table),
        );
        cubit.load(silent: true);
      default:
        showMessage(context, 'Meja ${table.number} ${statusLabel(table.status).toLowerCase()}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return TabPage(
      title: 'Denah Meja',
      subtitle: 'Ketuk meja untuk membuka, melihat pesanan, atau menandai bersih',
      child: BlocBuilder<TablesCubit, TablesState>(
        builder: (context, state) {
          final cubit = context.read<TablesCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChipRow(children: [
                for (final area in state.areas)
                  ChoiceChip(
                    label: Text('$area · ${state.tables.where((t) => t.area == area && t.status == 'OCCUPIED').length} terisi'),
                    selected: state.area == area,
                    onSelected: (_) => cubit.selectArea(area),
                  ),
              ]),
              ChipRow(children: [
                ChoiceChip(label: const Text('Semua'), selected: state.filter == null, onSelected: (_) => cubit.setFilter(null)),
                for (final status in tableStatuses)
                  ChoiceChip(
                    label: Text('${statusLabel(status)} · ${state.inArea.where((t) => t.status == status).length}'),
                    selected: state.filter == status,
                    onSelected: (_) => cubit.setFilter(status),
                  ),
              ]),
              const SizedBox(height: 8),
              Expanded(child: _body(context, state)),
            ],
          );
        },
      ),
    );
  }

  Widget _body(BuildContext context, TablesState state) {
    final cubit = context.read<TablesCubit>();
    if (state.tables.isEmpty && state.loading) return const Center(child: CircularProgressIndicator());
    if (state.tables.isEmpty && state.failure != null) return ErrorView(failure: state.failure!, onRetry: cubit.load);
    final tables = state.visible;
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: tables.isEmpty
          ? ListView(children: const [EmptyView(message: 'Tidak ada meja dengan status ini.', icon: Icons.table_restaurant_outlined)])
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 124,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: tables.length,
              itemBuilder: (context, i) => TableCard(table: tables[i], onTap: () => _onTap(context, tables[i])),
            ),
    );
  }
}

class _OpenTableSheet extends StatefulWidget {
  const _OpenTableSheet({required this.table, required this.canOrder});

  final RestaurantTable table;
  final bool canOrder;

  @override
  State<_OpenTableSheet> createState() => _OpenTableSheetState();
}

class _OpenTableSheetState extends State<_OpenTableSheet> {
  static const _max = 50;
  late int _guests = widget.table.capacity < 2 ? 1 : 2;

  void _set(int value) => setState(() => _guests = value.clamp(1, _max));

  @override
  Widget build(BuildContext context) {
    final t = widget.table;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Buka Meja ${t.number}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('${t.area} · Kapasitas ${t.capacity} kursi', style: const TextStyle(color: AppColors.ink600)),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Text('Jumlah tamu', style: TextStyle(fontWeight: FontWeight.w600))),
                IconButton.outlined(
                  tooltip: 'Kurangi tamu',
                  onPressed: _guests > 1 ? () => _set(_guests - 1) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 40,
                  child: Text('$_guests', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                IconButton.outlined(
                  tooltip: 'Tambah tamu',
                  onPressed: _guests < _max ? () => _set(_guests + 1) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final n in const [1, 2, 3, 4, 6])
                  ChoiceChip(label: Text('$n'), selected: _guests == n, onSelected: (_) => _set(n), backgroundColor: AppColors.ink100),
              ],
            ),
            if (_guests > t.capacity) ...[
              const SizedBox(height: 12),
              Text('Melebihi kapasitas meja (${t.capacity} kursi).',
                  style: TextStyle(color: StatusTone.warning.foreground, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, _guests),
              icon: const Icon(Icons.restaurant),
              label: Text(widget.canOrder ? 'Buka Meja & Pesan' : 'Buka Meja'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OccupiedSheet extends StatelessWidget {
  const _OccupiedSheet({required this.table});

  final RestaurantTable table;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().state.user!;
    final orderId = table.activeOrderId;
    void go(String path) {
      Navigator.pop(context);
      context.push(path);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Meja ${table.number}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text('${table.area} · ${statusLabel(table.status)}', style: const TextStyle(color: AppColors.ink600)),
            const SizedBox(height: 8),
            InfoRow('Jumlah tamu', '${table.guests ?? '-'} orang'),
            InfoRow('Lama terisi', minutesAgo(table.openedAt)),
            InfoRow('Tagihan berjalan', rp(table.runningTotal), bold: true),
            const SizedBox(height: 16),
            if (orderId == null && user.can('order:create'))
              FilledButton.icon(
                onPressed: () => go('/orders/new?tableId=${table.id}&table=${table.number}&pax=${table.guests ?? 1}'),
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Buat Pesanan'),
              ),
            if (orderId != null) ...[
              if (user.can('payment:create'))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton.icon(
                    onPressed: () => go('/checkout/$orderId'),
                    icon: const Icon(Icons.point_of_sale),
                    label: const Text('Minta Tagihan'),
                  ),
                ),
              Row(
                children: [
                  if (user.can('order:create'))
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: OutlinedButton(onPressed: () => go('/orders/$orderId/add'), child: const Text('Tambah Item')),
                      ),
                    ),
                  Expanded(child: OutlinedButton(onPressed: () => go('/orders/$orderId'), child: const Text('Detail Pesanan'))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
