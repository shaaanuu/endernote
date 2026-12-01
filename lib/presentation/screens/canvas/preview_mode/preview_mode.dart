import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/storage/storage_entry.dart';
import '../../../../data/storage/storage_service.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/markdown_theme.dart';

class PreviewMode extends StatelessWidget {
  PreviewMode({
    super.key,
    required this.entry,
  });

  final StorageEntry entry;

  final StorageService _storage = StorageService();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height -
          (kToolbarHeight - MediaQuery.of(context).padding.top),
      child: FutureBuilder<String>(
        future: _storage.readText(entry),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Error reading note: ${snapshot.error}',
                ),
              ),
            );
          }

          return Markdown(
            selectable: true,
            checkboxBuilder: (value) {
              return Transform.translate(
                offset: const Offset(0, 2),
                child: SizedBox(
                  height: 20,
                  child: Checkbox(
                    value: value,
                    side: BorderSide(
                      color: Theme.of(context)
                          .extension<EndernoteColors>()!
                          .clrText,
                      width: 1.5,
                    ),
                    activeColor:
                        Theme.of(context).extension<EndernoteColors>()!.clrText,
                    checkColor:
                        Theme.of(context).extension<EndernoteColors>()!.clrBase,
                    onChanged: (_) {},
                  ),
                ),
              );
            },
            data: snapshot.data ?? '',
            styleSheet: mdTheme(context),
            physics: const BouncingScrollPhysics(),
            onTapLink: (text, href, title) async {
              if (href == null || href.isEmpty) return;

              final uri = Uri.parse(href);

              if (uri.hasScheme) {
                await launchUrl(uri);
              } else {
                await launchUrl(
                  Uri(
                    scheme: 'https',
                    path: href,
                  ),
                );
              }
            },
          );
        },
      ),
    );
  }
}
