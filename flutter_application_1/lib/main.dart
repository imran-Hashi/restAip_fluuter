import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;




void main() {
  runApp(const GitHubMiniApp());
}

class GitHubMiniApp extends StatelessWidget {
  const GitHubMiniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GitHub Profile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const SearchScreen(),
    );
  }
}

/* =======================
   MODELS
======================= */

class GitHubUser {
  final String login;
  final String avatarUrl;
  final String htmlUrl;
  final String? name;
  final String? bio;
  final String? location;
  final int followers;
  final int following;
  final int publicRepos;

  GitHubUser({
    required this.login,
    required this.avatarUrl,
    required this.htmlUrl,
    required this.name,
    required this.bio,
    required this.location,
    required this.followers,
    required this.following,
    required this.publicRepos,
  });

  factory GitHubUser.fromJson(Map<String, dynamic> j) {
    return GitHubUser(
      login: j['login'] ?? '',
      avatarUrl: j['avatar_url'] ?? '',
      htmlUrl: j['html_url'] ?? '',
      name: j['name'],
      bio: j['bio'],
      location: j['location'],
      followers: (j['followers'] ?? 0) as int,
      following: (j['following'] ?? 0) as int,
      publicRepos: (j['public_repos'] ?? 0) as int,
    );
  }
}

class GitHubFollower {
  final String login;
  final String avatarUrl;
  final String htmlUrl;

  GitHubFollower({
    required this.login,
    required this.avatarUrl,
    required this.htmlUrl,
  });

  factory GitHubFollower.fromJson(Map<String, dynamic> j) {
    return GitHubFollower(
      login: j['login'] ?? '',
      avatarUrl: j['avatar_url'] ?? '',
      htmlUrl: j['html_url'] ?? '',
    );
  }
}

/* =======================
   API SERVICE
======================= */

class GitHubApi {
  static const _base = 'https://api.github.com';

  // headers: GitHub wuxuu jecel yahay User-Agent
  static Map<String, String> get _headers => {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'flutter-github-mini-app',
      };

  static Future<GitHubUser> getUser(String username) async {
    final uri = Uri.parse('$_base/users/$username');
    final res = await http.get(uri, headers: _headers);

    if (res.statusCode == 200) {
      return GitHubUser.fromJson(jsonDecode(res.body));
    } else if (res.statusCode == 404) {
      throw Exception('User lama helin (404)');
    } else {
      throw Exception('Error: ${res.statusCode}');
    }
  }

  static Future<List<GitHubFollower>> getFollowers(String username) async {
    final uri = Uri.parse('$_base/users/$username/followers?per_page=100');
    final res = await http.get(uri, headers: _headers);

    if (res.statusCode == 200) {
      final list = jsonDecode(res.body) as List;
      return list.map((e) => GitHubFollower.fromJson(e)).toList();
    } else {
      throw Exception('Followers error: ${res.statusCode}');
    }
  }
}

/* =======================
   UI - SEARCH
======================= */

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController(text: "ahmed-moha");
  bool _loading = false;

  Future<void> _go() async {
    final u = _controller.text.trim();
    if (u.isEmpty) return;

    setState(() => _loading = true);

    try {
      final user = await GitHubApi.getUser(u);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProfileScreen(userLogin: user.login)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GitHub Profile Viewer'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Geli GitHub username",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _go(),
                      decoration: const InputDecoration(
                        hintText: "e.g. ahmed-moha",
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _loading ? null : _go,
                        icon: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.person),
                        label: Text(_loading ? "Loading..." : "Open Profile"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              "App-kan wuxuu soo qaadanayaa profile + followers (sida sawirka API-ga).",
              textAlign: TextAlign.center,
            )
          ],
        ),
      ),
    );
  }
}

/* =======================
   UI - PROFILE
======================= */

class ProfileScreen extends StatefulWidget {
  final String userLogin;

  const ProfileScreen({super.key, required this.userLogin});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<GitHubUser> _future;

  @override
  void initState() {
    super.initState();
    _future = GitHubApi.getUser(widget.userLogin);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.userLogin)),
      body: FutureBuilder<GitHubUser>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _ErrorView(
              message: "${snap.error}",
              onRetry: () => setState(() => _future = GitHubApi.getUser(widget.userLogin)),
            );
          }

          final user = snap.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = GitHubApi.getUser(widget.userLogin));
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 34, backgroundImage: NetworkImage(user.avatarUrl)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name ?? user.login,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text("@${user.login}", style: const TextStyle(color: Colors.black54)),
                          if ((user.location ?? "").trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 16),
                                const SizedBox(width: 4),
                                Text(user.location!, style: const TextStyle(color: Colors.black54)),
                              ],
                            )
                          ],
                        ],
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),
                if ((user.bio ?? "").trim().isNotEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(user.bio!),
                    ),
                  ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    _StatChip(label: "Repos", value: user.publicRepos),
                    const SizedBox(width: 8),
                    _StatChip(label: "Followers", value: user.followers),
                    const SizedBox(width: 8),
                    _StatChip(label: "Following", value: user.following),
                  ],
                ),

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FollowersScreen(username: user.login),
                        ),
                      );
                    },
                    icon: const Icon(Icons.groups),
                    label: const Text("View Followers"),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Column(
            children: [
              Text(
                "$value",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}

/* =======================
   UI - FOLLOWERS
======================= */

class FollowersScreen extends StatefulWidget {
  final String username;

  const FollowersScreen({super.key, required this.username});

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  late Future<List<GitHubFollower>> _future;

  @override
  void initState() {
    super.initState();
    _future = GitHubApi.getFollowers(widget.username);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.username} - Followers")),
      body: FutureBuilder<List<GitHubFollower>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _ErrorView(
              message: "${snap.error}",
              onRetry: () => setState(() => _future = GitHubApi.getFollowers(widget.username)),
            );
          }

          final followers = snap.data!;
          if (followers.isEmpty) {
            return const Center(child: Text("Followers ma jiro"));
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = GitHubApi.getFollowers(widget.username));
              await _future;
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: followers.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final f = followers[i];
                return ListTile(
                  leading: CircleAvatar(backgroundImage: NetworkImage(f.avatarUrl)),
                  title: Text(f.login, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(f.htmlUrl, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(userLogin: f.login),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/* =======================
   ERROR WIDGET
======================= */

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
            )
          ],
        ),
      ),
    );
  }
}
