import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color purple = Color(0xFF7138C8);
const Color lightPurple = Color(0xFFF1EAFE);
const Color pagePurple = Color(0xFFF8F6FF);
const int maxAttempts = 10;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NumberGuessingApp());
}

// ============================================================
// GAME CONTROLLER
// ============================================================

class GameController extends ChangeNotifier {
  int minNumber = 1;
  int maxNumber = 100;
  int secretNumber = 0;
  int attempts = 0;
  int score = 0;
  int bestScore = 0;
  int gamesPlayed = 0;
  int wins = 0;
  int losses = 0;

  String difficulty = 'Medium';
  String playerName = 'Player';
  String hint = 'Enter a number and start guessing!';

  bool sound = true;
  bool darkMode = false;
  bool won = false;
  bool lost = false;

  List<Map<String, dynamic>> history = [];
  SharedPreferences? prefs;

  bool get gameOver => won || lost;

  double get progress => (attempts / maxAttempts).clamp(0.0, 1.0);

  int get pointsForCurrentWin => max(10, 100 - ((attempts - 1) * 10));

  Future<void> load() async {
    prefs = await SharedPreferences.getInstance();

    playerName = prefs!.getString('name') ?? 'Player';
    bestScore = prefs!.getInt('best') ?? 0;
    score = prefs!.getInt('score') ?? 0;
    gamesPlayed = prefs!.getInt('gamesPlayed') ?? 0;
    wins = prefs!.getInt('wins') ?? 0;
    losses = prefs!.getInt('losses') ?? 0;
    sound = prefs!.getBool('sound') ?? true;
    darkMode = prefs!.getBool('darkMode') ?? false;
    difficulty = prefs!.getString('difficulty') ?? 'Medium';

    _setDifficultyRange();

    final savedHistory = prefs!.getString('history');
    if (savedHistory != null && savedHistory.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedHistory) as List;
        history = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      } catch (_) {
        history = [];
      }
    }

    notifyListeners();
  }

  void _setDifficultyRange() {
    if (difficulty == 'Easy') {
      maxNumber = 50;
    } else if (difficulty == 'Hard') {
      maxNumber = 200;
    } else {
      difficulty = 'Medium';
      maxNumber = 100;
    }
  }

  void startGame() {
    secretNumber = Random().nextInt(maxNumber - minNumber + 1) + minNumber;
    attempts = 0;
    won = false;
    lost = false;
    hint = 'Guess a number between $minNumber and $maxNumber.';
    notifyListeners();
  }

  void guess(int number) {
    if (gameOver || secretNumber == 0) return;

    attempts++;

    if (number == secretNumber) {
      won = true;
      wins++;
      gamesPlayed++; // count only finished games
      final points = pointsForCurrentWin;
      score += points;
      if (score > bestScore) bestScore = score;
      hint = 'Amazing! You guessed the correct number!';
      _addHistory('Won', points);
    } else if (attempts >= maxAttempts) {
      lost = true;
      losses++;
      gamesPlayed++;
      hint = 'Game over! The secret number was $secretNumber.';
      _addHistory('Lost', 0);
    } else if (number > secretNumber) {
      hint = 'Too High! Try a smaller number.';
    } else {
      hint = 'Too Low! Try a bigger number.';
    }

    if (sound) {
      SystemSound.play(SystemSoundType.click);
    }
    save();
    notifyListeners();
  }

  void _addHistory(String result, int points) {
    history.insert(0, {
      'number': secretNumber,
      'attempts': attempts,
      'score': points,
      'result': result,
      'date': DateTime.now().toString(),
      'difficulty': difficulty,
    });
    if (history.length > 50) history.removeLast();
  }

  Future<void> save() async {
    await prefs?.setString('name', playerName);
    await prefs?.setInt('best', bestScore);
    await prefs?.setInt('score', score);
    await prefs?.setInt('gamesPlayed', gamesPlayed);
    await prefs?.setInt('wins', wins);
    await prefs?.setInt('losses', losses);
    await prefs?.setBool('sound', sound);
    await prefs?.setBool('darkMode', darkMode);
    await prefs?.setString('difficulty', difficulty);
    await prefs?.setString('history', jsonEncode(history));
  }

  void changeDifficulty(String value) {
    difficulty = value;
    _setDifficultyRange();
    save();
    notifyListeners();
  }

  void changeSound(bool value) {
    sound = value;
    save();
    notifyListeners();
  }

  void changeDarkMode(bool value) {
    darkMode = value;
    save();
    notifyListeners();
  }

  void updateName(String value) {
    if (value.trim().isEmpty) return;
    playerName = value.trim();
    save();
    notifyListeners();
  }

  void resetScores() {
    score = 0;
    bestScore = 0;
    gamesPlayed = 0;
    wins = 0;
    losses = 0;
    save();
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    save();
    notifyListeners();
  }
}

// ============================================================
// APP
// ============================================================

class NumberGuessingApp extends StatefulWidget {
  const NumberGuessingApp({super.key});

  @override
  State<NumberGuessingApp> createState() => _NumberGuessingAppState();
}

class _NumberGuessingAppState extends State<NumberGuessingApp> {
  final GameController game = GameController();

  @override
  void initState() {
    super.initState();
    game.load();
  }

  @override
  void dispose() {
    game.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Number Guessing Game',
          themeMode: game.darkMode ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(seedColor: purple),
            scaffoldBackgroundColor: pagePurple,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: purple,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.fromSeed(
              seedColor: purple,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF171321),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF211A30),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF292238),
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          home: SplashScreen(game: game),
        );
      },
    );
  }
}

// ============================================================
// SPLASH SCREEN
// ============================================================

class SplashScreen extends StatefulWidget {
  final GameController game;
  const SplashScreen({super.key, required this.game});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen(game: widget.game)),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: purple,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.casino_rounded,
                  size: 82, color: Colors.white),
            ),
            const SizedBox(height: 25),
            const Text(
              'NUMBER GUESSING',
              style: TextStyle(
                fontSize: 26,
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 9),
            const Text(
              'Think • Guess • Win',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 35),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// REUSABLE UI WIDGETS
// ============================================================

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF292238) : Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isDark ? Colors.white10 : purple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: purple, size: 27),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: purple,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

class MenuTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const MenuTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 17, vertical: 5),
        leading: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: lightPurple,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: purple),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right, color: purple),
        onTap: onTap,
      ),
    );
  }
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen extends StatelessWidget {
  final GameController game;
  const HomeScreen({super.key, required this.game});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder makes this screen refresh when game data changes
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'Number Guessing',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: 'Profile',
              onPressed: () => _open(context, ProfileScreen(game: game)),
              icon: const Icon(Icons.account_circle_rounded),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => _open(context, SettingsScreen(game: game)),
              icon: const Icon(Icons.settings_rounded),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(23),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7138C8), Color(0xFFAA7BEA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: purple.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'READY TO PLAY?',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Icon(Icons.auto_awesome,
                            color: Colors.white.withValues(alpha: 0.8)),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Text(
                      'Welcome, ${game.playerName}!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Can you find the secret number? Challenge your brain and beat your best score.',
                      style: TextStyle(color: Colors.white70, height: 1.4),
                    ),
                    const SizedBox(height: 21),
                    SizedBox(
                      width: double.infinity,
                      height: 53,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: purple,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: () {
                          game.startGame();
                          _open(context, GameScreen(game: game));
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 27),
                        label: const Text(
                          'PLAY NOW',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 23),
              const Text(
                'YOUR STATISTICS',
                style: TextStyle(
                    fontWeight: FontWeight.w900, letterSpacing: 0.8),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Games Played',
                      value: '${game.gamesPlayed}',
                      icon: Icons.sports_esports_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Wins',
                      value: '${game.wins}',
                      icon: Icons.emoji_events_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StatCard(
                      title: 'Best Score',
                      value: '${game.bestScore}',
                      icon: Icons.stars_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'QUICK ACCESS',
                style: TextStyle(
                    fontWeight: FontWeight.w900, letterSpacing: 0.8),
              ),
              const SizedBox(height: 10),
              MenuTile(
                title: 'Game History',
                subtitle: 'See your previous games',
                icon: Icons.history_rounded,
                onTap: () => _open(context, HistoryScreen(game: game)),
              ),
              MenuTile(
                title: 'My Profile',
                subtitle: 'Edit your player name and view stats',
                icon: Icons.person_rounded,
                onTap: () => _open(context, ProfileScreen(game: game)),
              ),
              MenuTile(
                title: 'Settings',
                subtitle: 'Difficulty, sound and appearance',
                icon: Icons.tune_rounded,
                onTap: () => _open(context, SettingsScreen(game: game)),
              ),
              const SizedBox(height: 15),
              Center(
                child: Text(
                  'GUESS SMART • HAVE FUN',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// GAME SCREEN
// ============================================================

class GameScreen extends StatefulWidget {
  final GameController game;
  const GameScreen({super.key, required this.game});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final ConfettiController confettiController =
      ConfettiController(duration: const Duration(seconds: 3));
  String enteredNumber = '';
  bool previousWon = false;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_watchGame);
  }

  void _watchGame() {
    if (widget.game.won && !previousWon) {
      confettiController.play();
    }
    previousWon = widget.game.won;
  }

  @override
  void dispose() {
    widget.game.removeListener(_watchGame);
    confettiController.dispose();
    super.dispose();
  }

  void addDigit(String digit) {
    if (widget.game.gameOver || enteredNumber.length >= 3) return;
    setState(() => enteredNumber += digit);
  }

  void removeDigit() {
    if (enteredNumber.isEmpty) return;
    setState(() {
      enteredNumber = enteredNumber.substring(0, enteredNumber.length - 1);
    });
  }

  void submit() {
    final number = int.tryParse(enteredNumber);
    if (number == null) {
      showAppMessage(context, 'Please enter a number first.');
      return;
    }
    if (number < widget.game.minNumber || number > widget.game.maxNumber) {
      showAppMessage(
        context,
        'Enter a number from ${widget.game.minNumber} to ${widget.game.maxNumber}.',
      );
      return;
    }
    widget.game.guess(number);
    setState(() => enteredNumber = '');
  }

  void playAgain() {
    previousWon = false;
    widget.game.startGame();
    setState(() => enteredNumber = '');
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF292238) : Colors.white;

    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Play Game')),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.casino_rounded,
                          color: purple, size: 48),
                      const SizedBox(height: 8),
                      const Text(
                        'GUESS THE NUMBER',
                        style: TextStyle(
                          color: purple,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Choose between ${game.minNumber} and ${game.maxNumber}',
                        style: TextStyle(color: Theme.of(context).hintColor),
                      ),
                      const SizedBox(height: 17),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Attempts',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            '${game.attempts}/$maxAttempts',
                            style: const TextStyle(
                                color: purple, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: game.progress,
                          minHeight: 10,
                          backgroundColor: lightPurple,
                          color: game.attempts >= 8 ? Colors.orange : purple,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: lightPurple,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: purple.withValues(alpha: 0.12)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'YOUR GUESS',
                        style: TextStyle(
                          color: purple,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        enteredNumber.isEmpty ? '?' : enteredNumber,
                        style: const TextStyle(
                          color: purple,
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildKeypad(isDark),
                const SizedBox(height: 12),
                // SUBMIT button (was missing in the original code)
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: game.gameOver ? null : submit,
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text(
                      'SUBMIT GUESS',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        game.won
                            ? Icons.emoji_events_rounded
                            : game.lost
                                ? Icons.sentiment_dissatisfied_rounded
                                : Icons.lightbulb_rounded,
                        color: purple,
                        size: 31,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        game.hint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: purple,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (game.won || game.lost) ...[
                        const SizedBox(height: 8),
                        Text(
                          game.won
                              ? 'You earned ${game.pointsForCurrentWin} points!'
                              : 'Better luck next time!',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: playAgain,
                            icon: const Icon(Icons.replay_rounded),
                            label: const Text('PLAY AGAIN'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: purple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.all(14),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: ConfettiWidget(
                  confettiController: confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  shouldLoop: false,
                  numberOfParticles: 25,
                  maxBlastForce: 22,
                  minBlastForce: 8,
                  emissionFrequency: 0.05,
                  gravity: 0.18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad(bool isDark) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '⌫'];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: keys.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) {
        final key = keys[index];
        final isAction = key == 'C' || key == '⌫';
        return ElevatedButton(
          onPressed: widget.game.gameOver
              ? null
              : () {
                  if (key == 'C') {
                    setState(() => enteredNumber = '');
                  } else if (key == '⌫') {
                    removeDigit();
                  } else {
                    addDigit(key);
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: isAction
                ? lightPurple
                : (isDark ? const Color(0xFF292238) : Colors.white),
            foregroundColor: purple,
            disabledBackgroundColor: Colors.grey.withValues(alpha: 0.15),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: purple.withValues(alpha: 0.12)),
            ),
          ),
          child: Text(
            key,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
        );
      },
    );
  }
}

// ============================================================
// HISTORY SCREEN
// ============================================================

class HistoryScreen extends StatelessWidget {
  final GameController game;
  const HistoryScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Game History'),
          actions: [
            if (game.history.isNotEmpty)
              IconButton(
                tooltip: 'Clear history',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => showDialog(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Clear History?'),
                    content: const Text('Delete all saved game records?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          game.clearHistory();
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: game.history.isEmpty
            ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history_rounded, color: purple, size: 75),
                    SizedBox(height: 12),
                    Text('No game history yet.'),
                    Text('Play a game to see your records here.'),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: game.history.length,
                itemBuilder: (context, index) {
                  final item = game.history[index];
                  final isWin = item['result'] == 'Won';
                  final date = (item['date'] ?? '').toString();
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isWin
                            ? const Color(0xFFE8F7EC)
                            : const Color(0xFFFFECEC),
                        child: Icon(
                          isWin ? Icons.emoji_events : Icons.close_rounded,
                          color: isWin ? Colors.green : Colors.red,
                        ),
                      ),
                      title: Text(
                        '${item['result'] ?? 'Game'} • Number ${item['number']}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${item['difficulty'] ?? 'Medium'} • ${item['attempts']} attempts\n${date.split('.').first}',
                      ),
                      isThreeLine: true,
                      trailing: Text(
                        '+${item['score']} pts',
                        style: const TextStyle(
                          color: purple,
                          fontWeight: FontWeight.w900,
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

// ============================================================
// PROFILE SCREEN
// ============================================================

class ProfileScreen extends StatefulWidget {
  final GameController game;
  const ProfileScreen({super.key, required this.game});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController nameController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.game.playerName);
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('My Profile')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 10),
            const Center(
              child: CircleAvatar(
                radius: 57,
                backgroundColor: lightPurple,
                child: Icon(Icons.person_rounded, color: purple, size: 70),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                game.playerName,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: nameController,
              maxLength: 20,
              decoration: InputDecoration(
                labelText: 'Player Name',
                prefixIcon: const Icon(Icons.person_outline),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 51,
              child: ElevatedButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) {
                    showAppMessage(context, 'Please enter your name.');
                    return;
                  }
                  game.updateName(nameController.text);
                  FocusScope.of(context).unfocus();
                  showAppMessage(context, 'Profile updated successfully!');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                ),
                child: const Text('SAVE PROFILE'),
              ),
            ),
            const SizedBox(height: 28),
            const Text('YOUR PERFORMANCE',
                style: TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Games Played',
                    value: '${game.gamesPlayed}',
                    icon: Icons.sports_esports,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    title: 'Wins',
                    value: '${game.wins}',
                    icon: Icons.emoji_events,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    title: 'Losses',
                    value: '${game.losses}',
                    icon: Icons.trending_down,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatCard(
                    title: 'Best Score',
                    value: '${game.bestScore}',
                    icon: Icons.stars,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SETTINGS SCREEN
// ============================================================

class SettingsScreen extends StatelessWidget {
  final GameController game;
  const SettingsScreen({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'GAME PREFERENCES',
              style: TextStyle(
                  color: purple,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7),
            ),
            const SizedBox(height: 10),
            Card(
              child: ListTile(
                leading: const Icon(Icons.speed_rounded, color: purple),
                title: const Text('Difficulty Level'),
                subtitle: Text('Current: ${game.difficulty}'),
                trailing: DropdownButton<String>(
                  value: game.difficulty,
                  items: ['Easy', 'Medium', 'Hard']
                      .map((level) => DropdownMenuItem(
                            value: level,
                            child: Text(level),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) game.changeDifficulty(value);
                  },
                ),
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.volume_up_rounded, color: purple),
                title: const Text('Sound Effects'),
                subtitle: const Text('Play a click sound when guessing'),
                value: game.sound,
                onChanged: game.changeSound,
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded, color: purple),
                title: const Text('Dark Mode'),
                subtitle: const Text('Use a dark appearance in the app'),
                value: game.darkMode,
                onChanged: game.changeDarkMode,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'GAME DATA',
              style: TextStyle(
                  color: purple,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7),
            ),
            const SizedBox(height: 10),
            MenuTile(
              title: 'Reset Statistics',
              subtitle: 'Reset scores, wins, losses and games played',
              icon: Icons.restart_alt_rounded,
              onTap: () => showDialog(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Reset Statistics?'),
                  content: const Text(
                      'Your scores and statistics will be reset. History will remain saved.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        game.resetScores();
                        Navigator.pop(dialogContext);
                        showAppMessage(context, 'Statistics reset.');
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              ),
            ),
            MenuTile(
              title: 'Clear Game History',
              subtitle: 'Delete all previous game records',
              icon: Icons.delete_outline_rounded,
              onTap: () => showDialog(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Clear History?'),
                  content: const Text('This action cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        game.clearHistory();
                        Navigator.pop(dialogContext);
                        showAppMessage(context, 'Game history cleared.');
                      },
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline_rounded, color: purple),
                title: Text('About Game'),
                subtitle: Text(
                  'Number Guessing Game\nVersion 2.0.0\nMade with Flutter',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}