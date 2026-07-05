import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/timer_entry.dart';
import '../services/storage.dart';

class TimersListPage extends StatefulWidget {
  const TimersListPage({super.key});

  @override
  State<TimersListPage> createState() => _TimersListPageState();
}

class _TimersListPageState extends State<TimersListPage> {
  List<TimerEntry> _list = [];
  double _rate = 30.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await StorageService.loadTimers();
    final r = await StorageService.getRate();
    setState(() => _list = l.reversed.toList());
    setState(() => _rate = r);
  }

  Future<void> _delete(String id) async {
    await StorageService.deleteTimer(id);
    await _load();
  }

  String _format(int secs) {
    final h = secs ~/ 3600;
    final m = (secs % 3600) ~/ 60;
    final s = secs % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _editName(TimerEntry e) async {
    final ctrl = TextEditingController(text: e.client);
    final res = await showDialog<String?>(context: context, builder: (c) => AlertDialog(
      title: const Text('Uredi ime stranke'),
      content: TextField(controller: ctrl),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Prekliči')), TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Shrani'))],
    ));
    if (res != null) {
      e.client = res.trim();
      final all = (await StorageService.loadTimers()).map((x) => x.id == e.id ? e : x).toList();
      await StorageService.saveTimers(all);
      await _load();
    }
  }

  Future<void> _editRate() async {
    final ctrl = TextEditingController(text: _rate.toStringAsFixed(2));
    final res = await showDialog<String?>(context: context, builder: (c) => AlertDialog(
      title: const Text('Uredi urni znesek (EUR/h)'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.numberWithOptions(decimal: true)),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Prekliči')), TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Shrani'))],
    ));
    if (res != null) {
      final parsed = double.tryParse(res.replaceAll(',', '.'));
      if (parsed != null) {
        await StorageService.setRate(parsed);
        setState(() => _rate = parsed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vsi tajmeri'), actions: [
        Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8.0), child: Text('€ ${_rate.toStringAsFixed(2)}/h'))),
        IconButton(icon: const Icon(Icons.edit), tooltip: 'Uredi urni znesek', onPressed: _editRate),
      ]),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _list.isEmpty
          ? ListView(children: [Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Ni shranjenih časov.')))])
            : ListView.builder(
                itemCount: _list.length,
                itemBuilder: (context, i) {
                  final e = _list[i];
                  return ListTile(
                    title: Text(e.client),
                    subtitle: Text('${_format(e.seconds)} — ${e.date.toLocal().toString().split('.').first}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _editName(e)),
                      IconButton(icon: const Icon(Icons.delete), onPressed: () => _delete(e.id)),
                      IconButton(
                        icon: const Icon(Icons.euro),
                        tooltip: 'Izračunaj plačilo',
                        onPressed: () async {
                          final hours = e.seconds / 3600.0;
                          final amount = hours * _rate; // EUR per hour (editable)
                          final formatted = amount.toStringAsFixed(2);
                          await showDialog<void>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Izračun plačila'),
                              content: Text('Za ${e.client} — ${_format(e.seconds)}\nPlačilo: € $formatted'),
                              actions: [
                                TextButton(
                                  onPressed: () {
                                    Clipboard.setData(ClipboardData(text: formatted));
                                    Navigator.pop(c);
                                  },
                                  child: const Text('Kopiraj'),
                                ),
                                TextButton(onPressed: () => Navigator.pop(c), child: const Text('Zapri')),
                              ],
                            ),
                          );
                        },
                      ),
                    ]),
                  );
                },
              ),
      ),
    );
  }
}
