import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/friend_provider.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final uid  = auth.currentUser?.uid ?? '';
      context.read<FriendProvider>().loadFriends(uid);
      context.read<FriendProvider>().loadSentRequests(uid);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme    = Theme.of(context);
    final auth     = context.watch<AuthProvider>();
    final provider = context.watch<FriendProvider>();
    final uid      = auth.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Amis'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search, size: 18),
                  const SizedBox(width: 6),
                  const Text('Rechercher'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.people, size: 18),
                  const SizedBox(width: 6),
                  Text('Mes amis (${provider.friends.length})'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // ─── Onglet Rechercher
          _SearchTab(uid: uid, auth: auth, provider: provider),
          // ─── Onglet Mes amis
          _FriendsTab(friends: provider.friends, loading: provider.loading),
        ],
      ),
    );
  }
}

// ─── Onglet Rechercher
class _SearchTab extends StatefulWidget {
  final String       uid;
  final AuthProvider auth;
  final FriendProvider provider;
  const _SearchTab({required this.uid, required this.auth, required this.provider});

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<_SearchTab> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme    = Theme.of(context);
    final provider = widget.provider;

    return Column(
      children: [
        // Barre recherche
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _ctrl,
            onChanged: (q) => provider.searchUsers(q, widget.uid),
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _ctrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _ctrl.clear();
                        provider.searchUsers('', widget.uid);
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.grey[100],
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),

        // Résultats
        Expanded(
          child: provider.loading
              ? const Center(child: CircularProgressIndicator())
              : provider.searchResults.isEmpty && _ctrl.text.isNotEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_search, size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text('Aucun utilisateur trouvé',
                              style: TextStyle(color: Colors.grey, fontSize: 15)),
                        ],
                      ),
                    )
                  : provider.searchResults.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline, size: 70, color: Colors.grey),
                              SizedBox(height: 12),
                              Text('Recherchez des utilisateurs',
                                  style: TextStyle(color: Colors.grey, fontSize: 15)),
                              SizedBox(height: 4),
                              Text('Tapez un nom ou un email',
                                  style: TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: provider.searchResults.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final user      = provider.searchResults[i];
                            final isFriend  = provider.isFriend(user.id);
                            final hasSent   = provider.hasRequestSent(user.id);

                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                                child: Text(
                                  user.nomComplet.isNotEmpty
                                      ? user.nomComplet[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(user.nomComplet,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(user.email,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              trailing: isFriend
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: Colors.green.shade200),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.check, color: Colors.green, size: 14),
                                          SizedBox(width: 4),
                                          Text('Amis', style: TextStyle(color: Colors.green, fontSize: 12)),
                                        ],
                                      ),
                                    )
                                  : hasSent
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.shade50,
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: Colors.orange.shade200),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.schedule, color: Colors.orange, size: 14),
                                              SizedBox(width: 4),
                                              Text('En attente', style: TextStyle(color: Colors.orange, fontSize: 12)),
                                            ],
                                          ),
                                        )
                                      : ElevatedButton.icon(
                                          onPressed: () async {
                                            await provider.sendRequest(
                                              fromUserId: widget.uid,
                                              fromName:   widget.auth.nomComplet,
                                              toUserId:   user.id,
                                            );
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(
                                                content: Text('Invitation envoyée à ${user.nomComplet} !'),
                                                backgroundColor: Colors.green,
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.person_add, size: 16),
                                          label: const Text('Inviter', style: TextStyle(fontSize: 12)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: theme.colorScheme.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(20)),
                                          ),
                                        ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

// ─── Onglet Mes amis
class _FriendsTab extends StatelessWidget {
  final List<FriendUser> friends;
  final bool             loading;
  const _FriendsTab({required this.friends, required this.loading});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (loading) return const Center(child: CircularProgressIndicator());

    if (friends.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 70, color: Colors.grey),
            SizedBox(height: 12),
            Text('Aucun ami pour l\'instant',
                style: TextStyle(color: Colors.grey, fontSize: 15)),
            SizedBox(height: 4),
            Text('Recherchez des utilisateurs pour les inviter',
                style: TextStyle(color: Colors.grey, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: friends.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final friend = friends[i];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
            child: Text(
              friend.nomComplet.isNotEmpty ? friend.nomComplet[0].toUpperCase() : '?',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(friend.nomComplet,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(friend.email,
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          trailing: const Icon(Icons.chat_bubble_outline, color: Colors.grey),
        );
      },
    );
  }
}