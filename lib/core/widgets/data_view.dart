import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../error/failure.dart';
import '../theme/app_colors.dart';

class DataState<T> extends Equatable {
  const DataState({this.data, this.loading = false, this.failure});

  final T? data;
  final bool loading;
  final Failure? failure;

  @override
  List<Object?> get props => [data, loading, failure];
}

/// Cubit serbaguna untuk halaman baca-data: muat, muat ulang, dan polling berkala (PRD S-09).
/// Filter halaman dibaca oleh [loader] lewat closure, lalu panggil [load] setelah filter berubah.
class DataCubit<T> extends Cubit<DataState<T>> {
  DataCubit(this._loader, {Duration? refreshEvery}) : super(DataState<T>(loading: true)) {
    load();
    if (refreshEvery != null) _timer = Timer.periodic(refreshEvery, (_) => load(silent: true));
  }

  final Future<T> Function() _loader;
  Timer? _timer;
  int _request = 0;

  /// [silent]: polling di latar, data lama tetap tampil dan error tidak menimpa layar.
  Future<void> load({bool silent = false}) async {
    final request = ++_request;
    if (!silent) emit(DataState<T>(data: state.data, loading: true));
    try {
      final data = await _loader();
      if (!isClosed && request == _request) emit(DataState<T>(data: data));
    } on Failure catch (failure) {
      if (isClosed || request != _request) return;
      if (!silent || state.data == null) emit(DataState<T>(data: state.data, failure: failure));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}

/// Menangani loading, error + Coba Lagi, data kosong, dan pull-to-refresh secara seragam.
/// [builder] harus mengembalikan widget yang bisa di-scroll (ListView/GridView/CustomScrollView).
class DataBuilder<T> extends StatelessWidget {
  const DataBuilder({super.key, required this.builder, this.isEmpty, this.empty});

  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DataCubit<T>, DataState<T>>(
      builder: (context, state) {
        final cubit = context.read<DataCubit<T>>();
        final data = state.data;
        if (data == null) {
          if (state.failure != null) return ErrorView(failure: state.failure!, onRetry: cubit.load);
          return const Center(child: CircularProgressIndicator());
        }
        final body = (isEmpty?.call(data) ?? false)
            ? ListView(children: [empty ?? const EmptyView(message: 'Belum ada data.')])
            : builder(context, data);
        return Column(
          children: [
            if (state.loading) const LinearProgressIndicator(minHeight: 2),
            if (state.failure != null) _InlineError(failure: state.failure!, onRetry: cubit.load),
            Expanded(child: RefreshIndicator(onRefresh: cubit.load, child: body)),
          ],
        );
      },
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final icon = switch (failure) {
      NetworkFailure() => Icons.wifi_off_rounded,
      ForbiddenFailure() => Icons.lock_outline,
      NotFoundFailure() => Icons.search_off_rounded,
      _ => Icons.error_outline,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.ink600),
            const SizedBox(height: 12),
            Text(failure.message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.ink700)),
            const SizedBox(height: 16),
            if (failure is! ForbiddenFailure && failure is! NotFoundFailure)
              OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StatusTone.danger.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          children: [
            Expanded(child: Text(failure.message, style: TextStyle(color: StatusTone.danger.foreground, fontSize: 13))),
            TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.ink300),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.ink600)),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
