import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:hazirol_mobile/core/design_system/widgets/izi_skeleton.dart';
import 'settings_widgets.dart';

/// Flutter's built-in license page uses a spinner for both the index and text.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final _packages = _loadPackages();

  Future<List<MapEntry<String, List<LicenseEntry>>>> _loadPackages() async {
    final packages = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final name in entry.packages) {
        (packages[name] ??= []).add(entry);
      }
    }
    return packages.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Lisenziyalar')),
        body: SafeArea(
          child: FutureBuilder(
            future: _packages,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Lisenziyalar yüklənmədi.'));
              }
              final packages = snapshot.data;
              if (packages == null) {
                return const IziListSkeleton(
                    rows: 8, padding: EdgeInsets.all(16));
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: packages.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ListTile(
                      title: Text('HazırOl',
                          style: Theme.of(context).textTheme.headlineSmall),
                      subtitle: const Text('Powered by Flutter'),
                    );
                  }
                  final package = packages[index - 1];
                  return ListTile(
                    title: Text(package.key),
                    subtitle: Text('${package.value.length} lisenziya'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      final paragraphs = SchedulerBinding.instance.scheduleTask(
                        () => [
                          for (final entry in package.value) ...[
                            ...entry.paragraphs,
                            null,
                          ],
                        ],
                        Priority.animation,
                      );
                      openSettings(
                          context, _LicenseText(package.key, paragraphs));
                    },
                  );
                },
              );
            },
          ),
        ),
      );
}

class _LicenseText extends StatelessWidget {
  const _LicenseText(this.title, this.paragraphs);

  final String title;
  final Future<List<LicenseParagraph?>> paragraphs;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: FutureBuilder(
            future: paragraphs,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Lisenziya yüklənmədi.'));
              }
              final lines = snapshot.data;
              if (lines == null) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: IziTextBlockSkeleton(),
                );
              }
              return SelectionArea(
                child: ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: lines.length,
                  itemBuilder: (context, index) {
                    final line = lines[index];
                    if (line == null) return const Divider(height: 32);
                    final centered =
                        line.indent == LicenseParagraph.centeredIndent;
                    return Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: centered ? 0 : 16.0 * line.indent,
                        bottom: 10,
                      ),
                      child: Text(line.text,
                          textAlign:
                              centered ? TextAlign.center : TextAlign.start),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
}
