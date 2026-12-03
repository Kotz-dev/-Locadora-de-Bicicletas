import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const MyApp());

class Bicicleta {
  final Object? id; // gerado pela API (int ou String)
  final String modelo;
  final String categoria;
  final double diaria;

  const Bicicleta({
    this.id,
    required this.modelo,
    required this.categoria,
    required this.diaria,
  });

  factory Bicicleta.fromJson(Map<String, dynamic> json) => Bicicleta(
        id: json['id'],
        modelo: '${json['modelo']}',
        categoria: '${json['categoria']}',
        // Alguns bancos devolvem DECIMAL como texto.
        diaria: double.parse('${json['diaria']}'),
      );

  Map<String, dynamic> toJson() =>
      {'modelo': modelo, 'categoria': categoria, 'diaria': diaria};
}

class BicicletaApi {
  BicicletaApi([http.Client? client]) : _client = client ?? http.Client();

  final http.Client _client;

  static String get baseUrl {
    const definida = String.fromEnvironment('API_URL');
    if (definida.isNotEmpty) return definida;
    final android =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${android ? '10.0.2.2' : 'localhost'}:3000/bicicletas';
  }

  static const _headers = {'Content-Type': 'application/json; charset=UTF-8'};
  static const _limite = Duration(seconds: 10);

  Future<List<Bicicleta>> listar() async {
    final r = await _client.get(Uri.parse(baseUrl)).timeout(_limite);
    _validar(r);
    final lista = jsonDecode(utf8.decode(r.bodyBytes)) as List;
    return lista
        .map((e) => Bicicleta.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST quando não há id; PUT quando há.
  Future<void> salvar(Bicicleta b) async {
    final corpo = jsonEncode(b.toJson());
    final r = await (b.id == null
            ? _client.post(Uri.parse(baseUrl), headers: _headers, body: corpo)
            : _client.put(Uri.parse('$baseUrl/${b.id}'),
                headers: _headers, body: corpo))
        .timeout(_limite);
    _validar(r);
  }

  Future<void> excluir(Object id) async {
    final r =
        await _client.delete(Uri.parse('$baseUrl/$id')).timeout(_limite);
    _validar(r);
  }

  void _validar(http.Response r) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('A API respondeu com status ${r.statusCode}');
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.api});

  final BicicletaApi? api;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Locadora de Bicicletas',
        theme: ThemeData(colorSchemeSeed: Colors.teal),
        home: ListaPage(api: api ?? BicicletaApi()),
      );
}

class ListaPage extends StatefulWidget {
  const ListaPage({super.key, required this.api});

  final BicicletaApi api;

  @override
  State<ListaPage> createState() => _ListaPageState();
}

class _ListaPageState extends State<ListaPage> {
  List<Bicicleta> _itens = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      final itens = await widget.api.listar();
      if (!mounted) return;
      setState(() => _itens = itens);
    } catch (e) {
      if (!mounted) return;
      setState(() => _erro = 'Não foi possível carregar a lista.\n$e');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _abrirFormulario([Bicicleta? bicicleta]) async {
    final salvou = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormPage(api: widget.api, bicicleta: bicicleta),
      ),
    );
    if (salvou == true && mounted) await _carregar();
  }

  Future<void> _excluir(Bicicleta b) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir bicicleta'),
        content: Text('Deseja excluir "${b.modelo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmou != true) return;
    try {
      await widget.api.excluir(b.id!);
      if (mounted) await _carregar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao excluir: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Locadora de Bicicletas'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _carregando ? null : _carregar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _corpo(),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Cadastrar',
        onPressed: _abrirFormulario,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _corpo() {
    if (_carregando) return const Center(child: CircularProgressIndicator());
    if (_erro != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erro!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _carregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }
    if (_itens.isEmpty) {
      return const Center(child: Text('Nenhuma bicicleta cadastrada.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _itens.length,
      itemBuilder: (context, i) {
        final b = _itens[i];
        return ListTile(
          title: Text(b.modelo),
          subtitle: Text('Categoria: ${b.categoria}\n'
              'Diária: R\$ ${b.diaria.toStringAsFixed(2)}'),
          isThreeLine: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit),
                onPressed: () => _abrirFormulario(b),
              ),
              IconButton(
                tooltip: 'Excluir',
                icon: const Icon(Icons.delete),
                onPressed: () => _excluir(b),
              ),
            ],
          ),
        );
      },
    );
  }
}

class FormPage extends StatefulWidget {
  const FormPage({super.key, required this.api, this.bicicleta});

  final BicicletaApi api;
  final Bicicleta? bicicleta;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _modelo =
      TextEditingController(text: widget.bicicleta?.modelo ?? '');
  late final _categoria =
      TextEditingController(text: widget.bicicleta?.categoria ?? '');
  late final _diaria =
      TextEditingController(text: widget.bicicleta?.diaria.toString() ?? '');
  bool _salvando = false;

  @override
  void dispose() {
    _modelo.dispose();
    _categoria.dispose();
    _diaria.dispose();
    super.dispose();
  }

  double? _numero(String texto) =>
      double.tryParse(texto.trim().replaceAll(',', '.'));

  String? _obrigatorio(String? v) =>
      v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await widget.api.salvar(Bicicleta(
        id: widget.bicicleta?.id,
        modelo: _modelo.text.trim(),
        categoria: _categoria.text.trim(),
        diaria: _numero(_diaria.text)!,
      ));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editando = widget.bicicleta != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(editando ? 'Editar bicicleta' : 'Nova bicicleta'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _modelo,
              decoration: const InputDecoration(labelText: 'Modelo'),
              validator: _obrigatorio,
            ),
            TextFormField(
              controller: _categoria,
              decoration: const InputDecoration(labelText: 'Categoria'),
              validator: _obrigatorio,
            ),
            TextFormField(
              controller: _diaria,
              decoration: const InputDecoration(labelText: 'Diária (R\$)'),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = _numero(v ?? '');
                return n == null || !n.isFinite || n <= 0
                    ? 'Informe um valor maior que zero'
                    : null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: Text(_salvando ? 'Salvando...' : 'Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}
