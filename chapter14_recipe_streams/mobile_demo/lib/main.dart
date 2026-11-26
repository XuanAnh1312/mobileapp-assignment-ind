import 'package:flutter/material.dart';

import 'bookmark_repository.dart';

const _origin = String.fromEnvironment(
  'DEMO_ORIGIN',
  defaultValue: 'http://10.0.2.2:8787',
);
const _green = Color(0xff315d46);
const _background = Color(0xfff4f7f0);

typedef Recipe = ({String id, String name, String description});

const recipes = <Recipe>[
  (id: '583898', name: 'Phở gà', description: 'Món nước'),
  (id: '737543', name: 'Bánh nhân gà', description: 'Bánh mặn'),
  (id: '296687', name: 'Món gà', description: 'Món chính'),
];

void main() => runApp(const RecipeApp());

class RecipeApp extends StatelessWidget {
  const RecipeApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Recipe Finder',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _green,
        surface: _background,
      ),
      scaffoldBackgroundColor: _background,
    ),
    home: const RecipeScreen(),
  );
}

class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key});

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  late final BookmarkRepository repository;
  late final Stream<BookmarkSnapshot> bookmarks;
  int selected = 0;

  @override
  void initState() {
    super.initState();
    repository = BookmarkRepository(Uri.parse(_origin));
    bookmarks = repository.watchBookmarks();
    repository.connect();
  }

  @override
  void dispose() {
    repository.dispose();
    super.dispose();
  }

  void save(Recipe recipe, bool value) {
    setState(() => selected = 1);
    repository.setBookmark(recipe.id, value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Recipe Finder')),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: (index) => setState(() => selected = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu),
              label: 'Công thức',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmarks_outlined),
              label: 'Bookmarks',
            ),
          ],
        ),
        body: SafeArea(
          child: StreamBuilder<BookmarkSnapshot>(
            stream: bookmarks,
            initialData: repository.current,
            builder: (context, snapshot) {
              final data = snapshot.data ?? repository.current;
              if (selected == 1 && data.traceId != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted &&
                      selected == 1 &&
                      WidgetsBinding.instance.lifecycleState ==
                          AppLifecycleState.resumed) {
                    repository.markRendered(data);
                  }
                });
              }
              final visible = selected == 0
                  ? recipes
                  : recipes
                        .where((recipe) => data.ids.contains(recipe.id))
                        .toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Text(
                    repository.error ??
                        (repository.connected
                            ? 'Backend đã kết nối'
                            : 'Đang kết nối backend…'),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: repository.error == null
                          ? _green
                          : theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    selected == 0 ? 'Chọn một công thức' : 'Công thức đã lưu',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (selected == 1)
                    Text('${data.ids.length} món · Phiên bản ${data.revision}'),
                  if (repository.saving)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(),
                    ),
                  const SizedBox(height: 10),
                  if (visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 22),
                      child: Text(
                        'Chưa có công thức đã lưu. Mở tab Công thức để chọn món.',
                      ),
                    ),
                  for (final recipe in visible)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            'assets/photos/${recipe.id}.jpg',
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: Text(
                          recipe.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(recipe.description),
                        trailing: TextButton(
                          onPressed: repository.connected && !repository.saving
                              ? () =>
                                    save(recipe, !data.ids.contains(recipe.id))
                              : null,
                          child: Text(
                            data.ids.contains(recipe.id) ? 'Bỏ lưu' : 'Lưu',
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
