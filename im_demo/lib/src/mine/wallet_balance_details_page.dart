import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:intl/intl.dart';

class WalletBalanceDetailsPage extends StatefulWidget {
  const WalletBalanceDetailsPage({super.key});

  @override
  State<WalletBalanceDetailsPage> createState() =>
      _WalletBalanceDetailsPageState();
}

class _WalletBalanceDetailsPageState extends State<WalletBalanceDetailsPage> {
  static const Color _pageBg = Colors.white;
  static const Color _textPrimary = Color(0xFF191919);
  static const Color _textSecondary = Color(0xFF888888);
  static const Color _divider = Color(0xFFEDEDED);
  static const Color _sectionBg = Color(0xFFF7F7F7);
  static const Color _incomeColor = Color(0xFFC89B5C);

  final List<BalanceLogItem> _items = <BalanceLogItem>[];
  final ScrollController _scrollController = ScrollController();

  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    BalanceLogService.instance.start();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _initialLoading) {
      return;
    }
    if (_scrollController.position.pixels <
        _scrollController.position.maxScrollExtent - 120) {
      return;
    }
    _loadMore();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _initialLoading = true;
      _errorText = null;
      _items.clear();
      _hasMore = true;
    });
    final result = await BalanceLogService.instance.fetchLogs();
    // ignore: avoid_print
    print(
      'ddd== balanceLog page initialLoad success=${result.isSuccess} '
      'code=${result.responseCode} count=${result.items.length}',
    );
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      // ignore: avoid_print
      print(
        'ddd== balanceLog page initialLoad failed code=${result.responseCode}',
      );
      setState(() {
        _initialLoading = false;
        _errorText =
            MoneyApiService.balanceLogsMessageForCode(result.responseCode);
      });
      return;
    }
    setState(() {
      _items
        ..clear()
        ..addAll(result.items);
      _initialLoading = false;
      _hasMore = result.items.isNotEmpty;
    });
  }

  Future<void> _loadMore() async {
    if (_items.isEmpty) {
      return;
    }
    setState(() => _loadingMore = true);
    final lastId = _items.last.id;
    // ignore: avoid_print
    print('ddd== balanceLog page loadMore lastId=$lastId');
    final result =
        await BalanceLogService.instance.fetchLogs(lastId: lastId);
    // ignore: avoid_print
    print(
      'ddd== balanceLog page loadMore success=${result.isSuccess} '
      'code=${result.responseCode} count=${result.items.length}',
    );
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      setState(() {
        _loadingMore = false;
        _errorText =
            MoneyApiService.balanceLogsMessageForCode(result.responseCode);
      });
      return;
    }
    setState(() {
      if (result.items.isEmpty) {
        _hasMore = false;
      } else {
        final existingIds = _items.map((e) => e.id).toSet();
        for (final item in result.items) {
          if (!existingIds.contains(item.id)) {
            _items.add(item);
          }
        }
        _hasMore = result.items.isNotEmpty;
      }
      _loadingMore = false;
    });
  }

  List<_BalanceLogMonthSection> _buildSections() {
    final sorted = List<BalanceLogItem>.from(_items)
      ..sort((a, b) => b.createdTsMs.compareTo(a.createdTsMs));
    final sections = <_BalanceLogMonthSection>[];
    for (final item in sorted) {
      final date = DateTime.fromMillisecondsSinceEpoch(item.createdTsMs);
      final key = '${date.year}-${date.month}';
      if (sections.isEmpty || sections.last.key != key) {
        sections.add(
          _BalanceLogMonthSection(
            key: key,
            year: date.year,
            month: date.month,
            items: <BalanceLogItem>[item],
          ),
        );
      } else {
        sections.last.items.add(item);
      }
    }
    return sections;
  }

  String _monthLabel(int year, int month) {
    return S.of(context).walletBalanceLogMonthLabel(year, month);
  }

  String _typeTitle(String type) {
    final s = S.of(context);
    return switch (type) {
      'recharge' => s.walletBalanceLogTypeRecharge,
      'red_packet_send' => s.walletBalanceLogTypeRedPacketSend,
      'red_packet_grab' => s.walletBalanceLogTypeRedPacketGrab,
      'red_packet_refund' => s.walletBalanceLogTypeRedPacketRefund,
      'transfer_send' => s.walletBalanceLogTypeTransferSend,
      'transfer_receive' => s.walletBalanceLogTypeTransferReceive,
      'transfer_reject' => s.walletBalanceLogTypeTransferReject,
      'transfer_refund' => s.walletBalanceLogTypeTransferRefund,
      _ => s.walletBalanceLogTypeUnknown,
    };
  }

  String _formatTime(BalanceLogItem item) {
    final date = DateTime.fromMillisecondsSinceEpoch(item.createdTsMs);
    return DateFormat('M月d日 HH:mm').format(date);
  }

  String _formatAmount(BalanceLogItem item) {
    final absValue = item.changeMoney.abs().toStringAsFixed(2);
    if (item.changeMoney > 0) {
      return '+$absValue';
    }
    if (item.changeMoney < 0) {
      return '-$absValue';
    }
    return absValue;
  }

  Widget _buildIcon(String type) {
    final Color bg;
    final IconData icon;
    switch (type) {
      case 'recharge':
        bg = const Color(0xFF07C160);
        icon = Icons.check;
      case 'red_packet_send':
      case 'red_packet_grab':
      case 'red_packet_refund':
        bg = const Color(0xFFFA9D3B);
        icon = Icons.card_giftcard;
      case 'transfer_send':
      case 'transfer_receive':
      case 'transfer_reject':
      case 'transfer_refund':
        bg = const Color(0xFF10AEFF);
        icon = Icons.swap_horiz;
      default:
        bg = const Color(0xFFB2B2B2);
        icon = Icons.receipt_long;
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  Widget _buildItem(BalanceLogItem item) {
    final amount = _formatAmount(item);
    final amountColor = item.isIncome ? _incomeColor : _textPrimary;
    return Container(
      color: _pageBg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIcon(item.type),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _typeTitle(item.type),
                  style: const TextStyle(
                    fontSize: 16,
                    color: _textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(item),
                  style: const TextStyle(
                    fontSize: 13,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 16,
              color: amountColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = _buildSections();
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: _textPrimary,
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          S.of(context).walletBalanceDetails,
          style: const TextStyle(
            fontSize: 17,
            color: _textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: _initialLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorText != null && _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _errorText!,
                        style: const TextStyle(color: _textSecondary),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _loadInitial,
                        child: Text(S.of(context).walletBalanceLogRetry),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadInitial,
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: sections.length + (_loadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= sections.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final section = sections[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            color: _sectionBg,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            child: Text(
                              _monthLabel(section.year, section.month),
                              style: const TextStyle(
                                fontSize: 14,
                                color: _textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          for (var i = 0; i < section.items.length; i++) ...[
                            _buildItem(section.items[i]),
                            if (i < section.items.length - 1)
                              const Divider(
                                height: 1,
                                thickness: 0.5,
                                color: _divider,
                                indent: 68,
                              ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
    );
  }
}

class _BalanceLogMonthSection {
  const _BalanceLogMonthSection({
    required this.key,
    required this.year,
    required this.month,
    required this.items,
  });

  final String key;
  final int year;
  final int month;
  final List<BalanceLogItem> items;
}
