import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_linear/iconsax_linear.dart';
import 'package:path/path.dart' as p;

import '../../../bloc/file/file_bloc.dart';
import '../../../bloc/file/file_events.dart';
import '../../../bloc/file/file_states.dart';
import '../../../data/storage/storage_entry.dart';
import '../../../data/storage/storage_service.dart';
import '../../theme/app_themes.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_drawer.dart';
import '../../widgets/custom_fab.dart';

class ScreenChestView extends StatefulWidget {
  const ScreenChestView({
    super.key,
  });

  @override
  State<ScreenChestView> createState() => _ScreenChestViewState();
}

class _ScreenChestViewState extends State<ScreenChestView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final StorageService _storage = StorageService();

  late Future<_ChestRouteData> _routeFuture;

  static const Map<String, Map<String, Object>> _fileConfig = {
    // Images.
    'png': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },
    'jpg': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },
    'jpeg': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },
    'gif': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },
    'bmp': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },
    'webp': {
      'icon': IconsaxLinear.gallery,
      'route': '/image-view',
    },

    // Videos.
    'mp4': {
      'icon': IconsaxLinear.video_play,
      'route': '/video-view',
    },
    'mkv': {
      'icon': IconsaxLinear.video_play,
      'route': '/video-view',
    },
    'mov': {
      'icon': IconsaxLinear.video_play,
      'route': '/video-view',
    },
    'avi': {
      'icon': IconsaxLinear.video_play,
      'route': '/video-view',
    },
    'webm': {
      'icon': IconsaxLinear.video_play,
      'route': '/video-view',
    },

    // Audio.
    'mp3': {
      'icon': IconsaxLinear.audio_square,
      'route': '/audio-view',
    },
    'wav': {
      'icon': IconsaxLinear.audio_square,
      'route': '/audio-view',
    },
    'flac': {
      'icon': IconsaxLinear.audio_square,
      'route': '/audio-view',
    },
    'aac': {
      'icon': IconsaxLinear.audio_square,
      'route': '/audio-view',
    },
    'ogg': {
      'icon': IconsaxLinear.audio_square,
      'route': '/audio-view',
    },

    // Documents.
    'pdf': {
      'icon': IconsaxLinear.image,
      'route': '/pdf-view',
    },
    'txt': {
      'icon': IconsaxLinear.document_text_1,
      'route': '/canvas',
    },
    'md': {
      'icon': IconsaxLinear.document_text_1,
      'route': '/canvas',
    },
    'doc': {
      'icon': IconsaxLinear.document_text_1,
      'route': '/doc-view',
    },
    'docx': {
      'icon': IconsaxLinear.document_text_1,
      'route': '/doc-view',
    },
    'rtf': {
      'icon': IconsaxLinear.document_text_1,
      'route': '/doc-view',
    },
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _routeFuture = _resolveRouteData();
  }

  Future<_ChestRouteData> _resolveRouteData() async {
    final rawArgs = ModalRoute.of(context)?.settings.arguments;

    final args = rawArgs is Map ? rawArgs : const <String, Object?>{};

    final currentArg = args['currentEntry'];
    final rootArg = args['rootEntry'];

    // New SAF-compatible route arguments.
    if (currentArg is StorageEntry && rootArg is StorageEntry) {
      final rawAncestors = args['ancestors'];

      final ancestors = rawAncestors is List
          ? rawAncestors.whereType<StorageEntry>().toList()
          : <StorageEntry>[rootArg];

      if (ancestors.isEmpty) {
        ancestors.add(rootArg);
      }

      if (ancestors.last.uri != currentArg.uri) {
        ancestors.add(currentArg);
      }

      return _ChestRouteData(
        rootEntry: rootArg,
        currentEntry: currentArg,
        ancestors: ancestors,
      );
    }

    // Backwards compatibility for desktop routes passing paths.
    final currentUri = (args['currentPath'] ??
            args['currentUri'] ??
            args['rootPath'] ??
            args['rootUri'])
        ?.toString();

    final rootUri =
        (args['rootPath'] ?? args['rootUri'] ?? currentUri)?.toString();

    if (currentUri == null || rootUri == null) {
      throw StateError(
        'Missing chest location. Reopen a chest from Welcome.',
      );
    }

    final root = await _storage.stat(rootUri);
    final current = await _storage.stat(currentUri);

    if (root == null || current == null) {
      throw StateError(
        'Folder access is no longer available. '
        'Select this folder again from Welcome.',
      );
    }

    return _ChestRouteData(
      rootEntry: root,
      currentEntry: current,
      ancestors: root.uri == current.uri ? [root] : [root, current],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ChestRouteData>(
      future: _routeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  snapshot.error?.toString() ?? 'Unable to open this chest.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return _buildChest(
          context,
          snapshot.data!,
        );
      },
    );
  }

  Widget _buildChest(
    BuildContext context,
    _ChestRouteData route,
  ) {
    final height = MediaQuery.of(context).size.height;

    return BlocProvider(
      create: (_) => FileBloc(storage: _storage)
        ..add(
          LoadFiles(route.currentEntry.uri),
        ),
      child: Scaffold(
        key: _scaffoldKey,
        appBar: CustomAppBar(
          leadingIcon: IconsaxLinear.menu,
          title: route.rootEntry.name,
          trailingIcon: IconsaxLinear.search_normal_1,
          onLeading: () {
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        drawer: CustomDrawer(),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: BlocBuilder<FileBloc, FileStates>(
              builder: (context, state) {
                if (state is FileLoading) {
                  return SizedBox(
                    height: height - 70,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (state is FileLoaded) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBreadcrumbs(context, route),
                      const SizedBox(height: 8),
                      if (state.files.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(
                            top: (height / 2) - 75,
                          ),
                          child: Center(
                            child: Text(
                              'This folder is empty…',
                              style: TextStyle(
                                fontSize: 16,
                                color: Theme.of(context)
                                    .extension<EndernoteColors>()
                                    ?.clrText
                                    .withAlpha(157),
                              ),
                            ),
                          ),
                        )
                      else
                        Material(
                          color: Theme.of(context)
                              .extension<EndernoteColors>()
                              ?.clrSecondary
                              .withAlpha(179),
                          borderRadius: BorderRadius.circular(10),
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                            ),
                            shrinkWrap: true,
                            itemCount: state.files.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final entry = state.files[index];

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                leading: Icon(
                                  _getIcon(entry),
                                  size: 18,
                                ),
                                title: Text(
                                  entry.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                  ),
                                ),
                                trailing: entry.isDirectory
                                    ? const Icon(
                                        IconsaxLinear.arrow_right_3,
                                        size: 18,
                                      )
                                    : null,
                                onTap: () => _openEntry(
                                  context,
                                  route,
                                  entry,
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 100),
                    ],
                  );
                }

                if (state is FileError) {
                  return SizedBox(
                    height: height - 70,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          state.msg,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }

                return SizedBox(
                  height: height - 70,
                  child: const Center(
                    child: Text('Unable to load this folder.'),
                  ),
                );
              },
            ),
          ),
        ),
        floatingActionButton: CustomFAB(
          directory: route.currentEntry,
        ),
      ),
    );
  }

  IconData _getIcon(StorageEntry entry) {
    if (entry.isDirectory) {
      return IconsaxLinear.folder;
    }

    final extension =
        p.extension(entry.name).replaceFirst('.', '').toLowerCase();

    return (_fileConfig[extension]?['icon'] as IconData?) ??
        IconsaxLinear.document;
  }

  String? _getRoute(StorageEntry entry) {
    if (entry.isDirectory) {
      return '/chest-view';
    }

    final extension =
        p.extension(entry.name).replaceFirst('.', '').toLowerCase();

    return _fileConfig[extension]?['route'] as String?;
  }

  void _openEntry(
    BuildContext context,
    _ChestRouteData route,
    StorageEntry entry,
  ) {
    if (entry.isDirectory) {
      final nextAncestors = [
        ...route.ancestors,
        entry,
      ];

      Navigator.pushReplacementNamed(
        context,
        '/chest-view',
        arguments: {
          'currentEntry': entry,
          'rootEntry': route.rootEntry,
          'ancestors': nextAncestors,
        },
      );

      return;
    }

    final destination = _getRoute(entry);

    if (destination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unsupported file: ${entry.name}'),
        ),
      );

      return;
    }

    Navigator.pushNamed(
      context,
      destination,
      arguments: destination == '/canvas' ? entry : entry.uri,
    );
  }

  Widget _buildBreadcrumbs(
    BuildContext context,
    _ChestRouteData route,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          route.ancestors.length,
          (index) {
            final ancestor = route.ancestors[index];

            final isCurrent = index == route.ancestors.length - 1;

            return Row(
              children: [
                GestureDetector(
                  onTap: isCurrent
                      ? null
                      : () {
                          final targetAncestors =
                              route.ancestors.take(index + 1).toList();

                          Navigator.pushReplacementNamed(
                            context,
                            '/chest-view',
                            arguments: {
                              'currentEntry': ancestor,
                              'rootEntry': route.rootEntry,
                              'ancestors': targetAncestors,
                            },
                          );
                        },
                  child: Text(
                    ancestor.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                      color: Theme.of(context)
                          .extension<EndernoteColors>()
                          ?.clrText
                          .withAlpha(isCurrent ? 230 : 179),
                    ),
                  ),
                ),
                if (!isCurrent)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                    ),
                    child: Icon(
                      IconsaxLinear.arrow_right_3,
                      size: 12,
                      color: Theme.of(context)
                          .extension<EndernoteColors>()
                          ?.clrTextSecondary
                          .withAlpha(179),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChestRouteData {
  const _ChestRouteData({
    required this.rootEntry,
    required this.currentEntry,
    required this.ancestors,
  });

  final StorageEntry rootEntry;
  final StorageEntry currentEntry;
  final List<StorageEntry> ancestors;
}
