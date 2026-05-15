import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/flashcard.dart';
import '../services/database_service.dart';
import '../services/tts_service.dart';

class QuizScreen extends StatefulWidget {
  final String materialId;

  const QuizScreen({super.key, required this.materialId});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  List<Flashcard> _flashcards = [];
  List<String> _currentOptions = [];
  int _currentIndex = 0;
  int _correctAnswers = 0;
  bool _isLoading = true;
  bool _isAnswered = false;
  bool _showHint = false;
  String? _selectedOption;

  late final AnimationController _animationController;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFlashcards());
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _loadFlashcards() {
    final db = context.read<DatabaseService>();
    final cards = db.getFlashcards(widget.materialId)..shuffle(_random);

    setState(() {
      _flashcards = cards;
      _currentIndex = 0;
      _correctAnswers = 0;
      _isLoading = false;
    });

    if (_flashcards.isNotEmpty) {
      _generateOptions();
      _animationController.forward(from: 0);
    }
  }

  void _generateOptions() {
    if (_currentIndex >= _flashcards.length) return;

    final currentCard = _flashcards[_currentIndex];
    final options = <String>{currentCard.indonesianTranslation};

    final candidates =
        _flashcards
            .map((card) => card.indonesianTranslation.trim())
            .where((text) => text.isNotEmpty)
            .where((text) => text != currentCard.indonesianTranslation)
            .toSet()
            .toList()
          ..shuffle(_random);

    for (final candidate in candidates) {
      if (options.length == 4) break;
      options.add(candidate);
    }

    setState(() {
      _currentOptions = options.toList()..shuffle(_random);
      _isAnswered = false;
      _showHint = false;
      _selectedOption = null;
    });

    _playAudio(currentCard.mandarinText, rate: 1);
  }

  Future<void> _playAudio(String text, {required double rate}) async {
    final tts = context.read<TtsService>();
    await tts.speak(text, rate: rate);
  }

  void _toggleHint() {
    if (_isAnswered) return;
    setState(() => _showHint = !_showHint);
  }

  void _handleAnswer(String option) {
    if (_isAnswered) return;

    final currentCard = _flashcards[_currentIndex];
    final isCorrect = option == currentCard.indonesianTranslation;

    setState(() {
      _isAnswered = true;
      _selectedOption = option;
      if (isCorrect) _correctAnswers++;
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (!mounted) return;

      if (_currentIndex < _flashcards.length - 1) {
        _animationController.reverse().then((_) {
          if (!mounted) return;
          setState(() => _currentIndex++);
          _generateOptions();
          _animationController.forward(from: 0);
        });
      } else {
        _showCompletionDialog();
      }
    });
  }

  void _showCompletionDialog() {
    final total = _flashcards.length;
    final score = total == 0 ? 0 : ((_correctAnswers / total) * 100).round();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Latihan selesai', textAlign: TextAlign.center),
        content: Text(
          'Skor Anda $_correctAnswers/$total ($score%).',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Kembali'),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _loadFlashcards();
            },
            child: const Text('Ulangi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        appBar: _QuizAppBar(title: 'Kuis'),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_flashcards.isEmpty) {
      return const Scaffold(
        appBar: _QuizAppBar(title: 'Kuis'),
        body: Center(child: Text('Tidak ada kata dalam materi ini.')),
      );
    }

    final currentCard = _flashcards[_currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4EF),
      appBar: _QuizAppBar(
        title: 'Kuis (${_currentIndex + 1}/${_flashcards.length})',
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 680;
            final hanziSize = constraints.maxWidth < 380 ? 58.0 : 76.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: FadeTransition(
                  opacity: _animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.98,
                      end: 1,
                    ).animate(_animation),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (_currentIndex + 1) / _flashcards.length,
                            minHeight: 8,
                            backgroundColor: const Color(0xFFE7DED1),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF5C7A67),
                            ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 20 : 32),
                        _QuestionCard(
                          card: currentCard,
                          hanziSize: hanziSize,
                          showHint: _showHint,
                          onToggleHint: _toggleHint,
                          onPlayNormal: () =>
                              _playAudio(currentCard.mandarinText, rate: 1),
                          onPlaySlow: () =>
                              _playAudio(currentCard.mandarinText, rate: 0.58),
                        ),
                        SizedBox(height: isCompact ? 20 : 32),
                        Text(
                          'Pilih arti yang paling tepat',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: const Color(0xFF5E625B),
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 12),
                        ..._currentOptions.map(
                          (option) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AnswerButton(
                              option: option,
                              correctAnswer: currentCard.indonesianTranslation,
                              isAnswered: _isAnswered,
                              isSelected: option == _selectedOption,
                              onTap: () => _handleAnswer(option),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QuizAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const _QuizAppBar({required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: Text(title), scrolledUnderElevation: 0);
  }
}

class _QuestionCard extends StatelessWidget {
  final Flashcard card;
  final double hanziSize;
  final bool showHint;
  final VoidCallback onPlayNormal;
  final VoidCallback onPlaySlow;
  final VoidCallback onToggleHint;

  const _QuestionCard({
    required this.card,
    required this.hanziSize,
    required this.showHint,
    required this.onPlayNormal,
    required this.onPlaySlow,
    required this.onToggleHint,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFFFFFCF7),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE7DED1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                card.mandarinText,
                style: TextStyle(
                  fontSize: hanziSize,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF2B2F2A),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              card.pinyin,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                color: const Color(0xFF6C7068),
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                _AudioActionButton(
                  icon: Icons.volume_up_rounded,
                  label: 'Normal',
                  tooltip: 'Putar suara normal',
                  onPressed: onPlayNormal,
                ),
                _AudioActionButton(
                  icon: Icons.slow_motion_video_rounded,
                  label: 'Lambat',
                  tooltip: 'Putar suara lambat',
                  onPressed: onPlaySlow,
                ),
                _AudioActionButton(
                  icon: showHint
                      ? Icons.visibility_off_rounded
                      : Icons.lightbulb_rounded,
                  label: showHint ? 'Tutup' : 'Hint',
                  tooltip: showHint ? 'Sembunyikan jawaban' : 'Lihat hint',
                  onPressed: onToggleHint,
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: showHint
                  ? Container(
                      key: const ValueKey('hint'),
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 18),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4EFE6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2D8CA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lightbulb_rounded,
                            color: Color(0xFF8A6F3D),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Jawaban: ${card.indonesianTranslation}',
                              style: const TextStyle(
                                color: Color(0xFF5E625B),
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(key: ValueKey('no-hint')),
            ),
          ],
        ),
      ),
    );
  }
}

class _AudioActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  const _AudioActionButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  final String option;
  final String correctAnswer;
  final bool isAnswered;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnswerButton({
    required this.option,
    required this.correctAnswer,
    required this.isAnswered,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    Color background = const Color(0xFFFFFCF7);
    Color foreground = const Color(0xFF2B2F2A);
    Color border = const Color(0xFFE2D8CA);
    IconData? statusIcon;

    if (isAnswered && option == correctAnswer) {
      background = const Color(0xFFEAF5ED);
      foreground = const Color(0xFF35634C);
      border = const Color(0xFF6FA783);
      statusIcon = Icons.check_circle_rounded;
    } else if (isAnswered && isSelected) {
      background = const Color(0xFFFFF1EF);
      foreground = const Color(0xFF9A4E43);
      border = const Color(0xFFD18B80);
      statusIcon = Icons.cancel_rounded;
    }

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isAnswered ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: 1.4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  option,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
              ),
              if (statusIcon != null) ...[
                const SizedBox(width: 8),
                Icon(statusIcon, color: foreground),
              ] else
                Icon(Icons.chevron_right, color: colorScheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}
