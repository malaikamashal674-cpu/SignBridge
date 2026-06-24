import 'package:flutter/material.dart';
import '../services/history_store.dart';
import '../utils/app_colors.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _activeTab = 'All';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  final HistoryStore _historyStore = HistoryStore.instance;

  List<HistoryEntry> get _filtered {
    return _historyStore.entries.where((item) {
      final matchTab = _activeTab == 'All' ||
          (_activeTab == 'Translation' && item.type == 'Translate') ||
          (_activeTab == 'Conversation' && item.type == 'Conversation');
      final query = _searchQuery.toLowerCase();
      final matchSearch = query.isEmpty ||
          item.title.toLowerCase().contains(query) ||
          item.text.toLowerCase().contains(query) ||
          (item.sourceText?.toLowerCase().contains(query) ?? false) ||
          (item.translatedText?.toLowerCase().contains(query) ?? false) ||
          (item.signSequence?.toLowerCase().contains(query) ?? false);
      return matchTab && matchSearch;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _historyStore.addListener(_onHistoryChanged);
    _historyStore.load();
  }

  void _onHistoryChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _historyStore.removeListener(_onHistoryChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      children: [
                        _buildSearchBar(),
                        const SizedBox(height: 10),
                        _buildTabs(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _filtered.isEmpty
                        ? _buildEmpty()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) =>
                                _buildHistoryCard(_filtered[i]),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.back_hand_rounded,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 8),
          const Text('History',
              style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 18)),
          const Spacer(),
          GestureDetector(
            onTap: _historyStore.clear,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10)),
              child: const Text('Clear',
                  style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _searchQuery = v),
      style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search history...',
        hintStyle:
            const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded,
            color: AppColors.textSecondary, size: 18),
        suffixIcon: _searchQuery.isNotEmpty
            ? GestureDetector(
                onTap: () => setState(() {
                  _searchQuery = '';
                  _searchCtrl.clear();
                }),
                child: const Icon(Icons.close_rounded,
                    color: AppColors.textSecondary, size: 16),
              )
            : null,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border, width: 0.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border, width: 0.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1)),
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ['All', 'Translation', 'Conversation'];
    return Row(
      children: tabs.map((tab) {
        final active = _activeTab == tab;
        return GestureDetector(
          onTap: () => setState(() => _activeTab = tab),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: active ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: active ? AppColors.primary : AppColors.border,
                  width: 0.5),
            ),
            child: Text(
              tab,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppColors.textSecondary),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryCard(HistoryEntry item) {
    return GestureDetector(
      onTap: () => _showHistoryDetail(item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: _iconBg(item),
                  borderRadius: BorderRadius.circular(13)),
              child: Icon(_icon(item), color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(_meta(item),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: AppColors.badgeBg,
                        borderRadius: BorderRadius.circular(5)),
                    child: Text(item.badge,
                        style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }

  void _showHistoryDetail(HistoryEntry item) {
    final isTranslation = item.type == 'Translate';
    final isTextToSign = item.type == 'TextToSign';
    final isConversation = item.type == 'Conversation';
    final sourceText = item.sourceText ?? _splitTranslation(item).$1;
    final translatedText = item.translatedText ?? _splitTranslation(item).$2;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isTranslation
                    ? 'Translation Detail'
                    : isTextToSign
                        ? 'Text to Sign Detail'
                        : isConversation
                            ? 'Conversation Message'
                            : 'Detected Phrase',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              if (isTranslation) ...[
                _detailRow('Original phrase', sourceText),
                _detailRow('Translated phrase', translatedText),
                _detailRow(
                  'Languages',
                  '${item.sourceLanguage ?? 'English'} → ${item.targetLanguage ?? item.badge}',
                ),
              ] else if (isTextToSign) ...[
                _detailRow('Original text', item.text),
                _detailRow('Sign sequence', item.signSequence ?? '-'),
              ] else if (isConversation) ...[
                _detailRow('Message', item.text),
                _detailRow(
                  'Side',
                  item.messageSide == 'deaf' ? 'Deaf / Mute' : 'Hearing',
                ),
                _detailRow('Input', item.inputMethod ?? item.badge),
                if (item.confidence != null && item.confidence!.isNotEmpty)
                  _detailRow('Confidence', item.confidence!),
                if (item.signSequence != null && item.signSequence!.isNotEmpty)
                  _detailRow('Sign sequence', item.signSequence!),
              ] else
                _detailRow('Detected phrase', item.text),
              _detailRow('Saved', _timeAgo(item.updatedAt)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  (String, String) _splitTranslation(HistoryEntry item) {
    final parts = item.text.split('→');
    if (parts.length < 2) return (item.text, '');
    return (parts.first.trim(), parts.sublist(1).join('→').trim());
  }

  String _meta(HistoryEntry item) {
    return '${_timeAgo(item.updatedAt)} · ${item.text.length} chars · ${item.type}';
  }

  String _timeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays == 1) return 'Yesterday';
    return '${difference.inDays} days ago';
  }

  Color _iconBg(HistoryEntry item) {
    if (item.type == 'Camera') return AppColors.accent1;
    if (item.type == 'TextToSign') return AppColors.accent5;
    if (item.type == 'Conversation') return AppColors.accent4;
    return AppColors.accent2;
  }

  IconData _icon(HistoryEntry item) {
    if (item.type == 'Camera') return Icons.videocam_rounded;
    if (item.type == 'TextToSign') return Icons.gesture_rounded;
    if (item.type == 'Conversation') return Icons.forum_rounded;
    return Icons.translate_rounded;
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_rounded, size: 60, color: AppColors.border),
          SizedBox(height: 12),
          Text('No history found',
              style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
